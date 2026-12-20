{ lib, ... }:
let
  toYamlDocs = lib.concatMapStringsSep "\n---\n" (lib.generators.toYAML { });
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
          nodeRegistration = {
            taints = [ ];
            kubeletExtraArgs = [
              {
                name = "node-labels";
                value = "node-role.kubernetes.io/worker=";
              }
            ];
          };

          initConfig = {
            apiVersion = "kubeadm.k8s.io/v1beta4";
            kind = "InitConfiguration";
            localAPIEndpoint.advertiseAddress = nodeAddress;
            bootstrapTokens = [
              {
                token = config.sops.placeholder.k8s_bootstrap_token;
                ttl = "0s";
                description = "static cluster join token";
              }
            ];
            inherit nodeRegistration;
            skipPhases = [ "addon/kube-proxy" ];
          };

          # https://github.com/prometheus-operator/kube-prometheus/blob/main/docs/kube-prometheus-on-kubeadm.md
          # https://github.com/kubernetes/kubeadm/issues/2388
          clusterConfig = {
            apiVersion = "kubeadm.k8s.io/v1beta4";
            kind = "ClusterConfiguration";
            controlPlaneEndpoint = "${vip}:${toString frontendPort}";
            controllerManager.extraArgs = [
              {
                name = "bind-address";
                value = "0.0.0.0";
              }
            ];
            scheduler.extraArgs = [
              {
                name = "bind-address";
                value = "0.0.0.0";
              }
            ];
            etcd.local.extraArgs = [
              {
                name = "listen-metrics-urls";
                value = "http://0.0.0.0:2381";
              }
            ];
            apiServer.certSANs = [ vip ];
          };

          kubeletConfig = {
            apiVersion = "kubelet.config.k8s.io/v1beta1";
            kind = "KubeletConfiguration";
            shutdownGracePeriod = "60s";
            shutdownGracePeriodCriticalPods = "30s";
          };

          joinConfig = {
            apiVersion = "kubeadm.k8s.io/v1beta4";
            kind = "JoinConfiguration";
            discovery.bootstrapToken = {
              apiServerEndpoint = "${vip}:${toString frontendPort}";
              token = config.sops.placeholder.k8s_bootstrap_token;
              caCertHashes = [ config.sops.placeholder.k8s_ca_cert_hash ];
            };
            controlPlane.localAPIEndpoint.advertiseAddress = nodeAddress;
            inherit nodeRegistration;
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
