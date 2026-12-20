{ config, ... }:
{
  flake.aspects.kubernetes.provides.control-plane =
    {
      vip,
      frontendPort ? 16443,
      ...
    }@args:
    {
      includes = [
        config.flake.aspects.kubernetes
        (config.flake.aspects.kubernetes._.cluster-ip args)
      ];

      nixos.systemd.tmpfiles.rules = [
        "d /root/.kube 0700 root root -"
        "L+ /root/.kube/config - - - - /etc/kubernetes/admin.conf"
      ];

      nixos.environment.etc."kubeadm.yaml".text = ''
        # https://github.com/prometheus-operator/kube-prometheus/blob/main/docs/kube-prometheus-on-kubeadm.md
        # https://github.com/kubernetes/kubeadm/issues/2388
        apiVersion: kubeadm.k8s.io/v1beta3
        kind: ClusterConfiguration
        controlPlaneEndpoint: ${vip}:${toString frontendPort}
        controllerManager:
          extraArgs:
            bind-address: "0.0.0.0"
        scheduler:
          extraArgs:
            bind-address: "0.0.0.0"
        etcd:
          local:
            extraArgs:
              listen-metrics-urls: http://0.0.0.0:2381
        apiServer:
          certSANs:
            - ${vip}
      '';
    };
}
