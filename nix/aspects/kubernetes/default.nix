{ config, ... }:
let
  inherit (config.flake) overlays;
in
{
  flake.aspects.kubernetes = {
    includes = [
      config.flake.aspects.cri-o
    ];

    nixos =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        kubePackages = with pkgs; [
          # keep-sorted start
          cni-plugins
          conntrack-tools
          cri-o
          cri-tools
          cryptsetup
          ethtool
          iproute2
          iptables
          kmod
          kubernetes
          nfs-utils
          openiscsi
          socat
          util-linux
          xfsprogs
          # keep-sorted end
        ];
      in
      {
        key = "nix/aspects/kubernetes/default.nix#nixos";

        nixpkgs.overlays = [ overlays.kubernetes ];

        # Kubernetes requires swap disabled
        swapDevices = lib.mkForce [ ];
        zramSwap.enable = lib.mkDefault false;

        # Cilium/k8s manages eBPF and iptables directly
        networking.firewall.enable = lib.mkDefault false;

        assertions = [
          {
            assertion = !config.networking.firewall.enable;
            message = "kubernetes aspect conflicts with networking.firewall.enable (Cilium/k8s manages eBPF and iptables directly)";
          }
        ];

        boot.kernelModules = [
          "br_netfilter"
          "dm_crypt"
          "iscsi_tcp"
          "overlay"
        ];

        boot.kernel.sysctl = {
          "net.bridge.bridge-nf-call-iptables" = 1;
          "net.bridge.bridge-nf-call-ip6tables" = 1;
          "net.ipv4.ip_forward" = 1;

          "net.ipv4.conf.all.arp_ignore" = 1;
          "net.ipv4.conf.all.arp_announce" = 2;

          "fs.inotify.max_user_watches" = 1048576;
          "fs.inotify.max_user_instances" = 1048576;
          "fs.inotify.max_queued_events" = 1048576;
        };

        services.logind = {
          enable = true;
          settings.Login.InhibitDelayMaxSec = lib.mkDefault 65;
        };

        services.openiscsi = {
          enable = true;
          name = "iqn.2020-08.org.linux-iscsi.initiatorhost:${config.networking.hostName}";
        };

        environment.systemPackages = kubePackages;

        # Ensure directories expected by kubeadm / CNI / CSI plugins exist
        systemd.tmpfiles.rules = [
          "L+ /usr/local/bin - - - - /run/current-system/sw/bin"
          "d /etc/kubernetes/manifests 0755 root root -"
          "d /opt/cni/bin 0755 root root -"
          "d /var/lib/kubelet 0755 root root -"
        ];

        # kubelet systemd unit wired to kubeadm's generated flags & config
        systemd.services.kubelet = {
          description = "kubelet: The Kubernetes Node Agent";
          documentation = [ "https://kubernetes.io/docs/" ];
          after = [
            "crio.service"
            "network-online.target"
            "systemd-logind.service"
          ];
          wants = [
            "crio.service"
            "network-online.target"
            "systemd-logind.service"
          ];
          wantedBy = [ "multi-user.target" ];

          path = kubePackages;

          environment = {
            KUBELET_KUBECONFIG_ARGS = "--bootstrap-kubeconfig=/etc/kubernetes/bootstrap-kubelet.conf --kubeconfig=/etc/kubernetes/kubelet.conf";
            KUBELET_CONFIG_ARGS = "--config=/var/lib/kubelet/config.yaml";
          };

          startLimitIntervalSec = 0;

          unitConfig.ConditionPathExists = "/var/lib/kubelet/config.yaml";

          serviceConfig = {
            EnvironmentFile = [
              "-/var/lib/kubelet/kubeadm-flags.env"
              "-/etc/sysconfig/kubelet"
            ];
            ExecStart = "${pkgs.kubernetes}/bin/kubelet $KUBELET_KUBECONFIG_ARGS $KUBELET_CONFIG_ARGS $KUBELET_KUBEADM_ARGS $KUBELET_EXTRA_ARGS";
            Restart = "always";
            RestartSec = 10;
            Delegate = true;
            KillMode = "process";
            OOMScoreAdjust = -999;
            Slice = "system.slice";
            CPUAccounting = true;
            MemoryAccounting = true;
          };
        };
      };
  };
}
