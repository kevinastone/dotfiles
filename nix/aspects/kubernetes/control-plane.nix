{ config, ... }:
{
  flake.aspects.kubernetes.provides.control-plane =
    {
      vip,
      nodeAddress,
      frontendPort ? 16443,
    }:
    {
      includes = [
        config.flake.aspects.kubernetes
      ];

      nixos.systemd.services.kubelet.environment.KUBELET_EXTRA_ARGS = "--node-ip=${nodeAddress}";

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
