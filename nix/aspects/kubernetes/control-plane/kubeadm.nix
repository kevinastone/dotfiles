{ lib, ... }:
let
  toYamlDocs = lib.concatMapStringsSep "\n---\n" (lib.generators.toYAML { });
  arg = name: value: { inherit name value; };
  apiVersion = "kubeadm.k8s.io/v1beta4";
in
{
  flake.aspects.kubernetes.provides.kubeadm =
    {
      vip,
      nodeAddress,
      frontendPort ? 16443,
    }:
    {
      nixos =
        { config, ... }:
        let
          endpoint = "${vip}:${toString frontendPort}";
          token = config.sops.placeholder.k8s_bootstrap_token;
          localAPIEndpoint.advertiseAddress = nodeAddress;

          nodeRegistration = {
            taints = [ ];
            kubeletExtraArgs = [ (arg "node-labels" "node-role.kubernetes.io/worker=") ];
          };

          # Bind control-plane metrics endpoints on all interfaces for Prometheus scraping:
          # https://github.com/prometheus-operator/kube-prometheus/blob/main/docs/kube-prometheus-on-kubeadm.md
          # https://github.com/kubernetes/kubeadm/issues/2388
          bindAll = [ (arg "bind-address" "0.0.0.0") ];

          initConfig = {
            inherit apiVersion localAPIEndpoint nodeRegistration;
            kind = "InitConfiguration";
            bootstrapTokens = [
              {
                inherit token;
                ttl = "0s";
                description = "static cluster join token";
              }
            ];
            skipPhases = [ "addon/kube-proxy" ];
          };

          clusterConfig = {
            inherit apiVersion;
            kind = "ClusterConfiguration";
            controlPlaneEndpoint = endpoint;
            controllerManager.extraArgs = bindAll;
            scheduler.extraArgs = bindAll;
            etcd.local.extraArgs = [ (arg "listen-metrics-urls" "http://0.0.0.0:2381") ];
            apiServer.certSANs = [ vip ];
          };

          kubeletConfig = {
            apiVersion = "kubelet.config.k8s.io/v1beta1";
            kind = "KubeletConfiguration";
            shutdownGracePeriod = "60s";
            shutdownGracePeriodCriticalPods = "30s";
          };

          joinConfig = {
            inherit apiVersion nodeRegistration;
            kind = "JoinConfiguration";
            controlPlane = { inherit localAPIEndpoint; };
            discovery.bootstrapToken = {
              inherit token;
              apiServerEndpoint = endpoint;
              caCertHashes = [ config.sops.placeholder.k8s_ca_cert_hash ];
            };
          };
        in
        {
          sops.templates."kubeadm-init.yaml" = {
            mode = "0400";
            content = toYamlDocs [
              initConfig
              clusterConfig
              kubeletConfig
            ];
          };

          sops.templates."kubeadm-join.yaml" = {
            mode = "0400";
            content = toYamlDocs [ joinConfig ];
          };
        };
    };
}
