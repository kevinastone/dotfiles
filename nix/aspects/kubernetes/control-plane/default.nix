{ config, ... }:
{
  flake.aspects.kubernetes.provides.control-plane =
    {
      vip,
      nodeAddress,
      pkiSopsFile,
      frontendPort ? 16443,
    }:
    {
      includes = [
        config.flake.aspects.kubernetes
        config.flake.aspects.kubernetes._.helpers
        (config.flake.aspects.kubernetes._.pki pkiSopsFile)
        (config.flake.aspects.kubernetes._.kubeadm {
          inherit vip nodeAddress frontendPort;
        })
      ];

      nixos = {
        systemd.services.kubelet.environment.KUBELET_EXTRA_ARGS = "--node-ip=${nodeAddress}";

        systemd.tmpfiles.rules = [
          "d /root/.kube 0700 root root -"
          "L+ /root/.kube/config - - - - /etc/kubernetes/admin.conf"
        ];
      };
    };
}
