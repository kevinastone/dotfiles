{ config, ... }:
let
  hostName = "ser5max";
in
{
  k8sCluster.nodes.${hostName} = {
    address = "192.168.120.6/23";
    priority = 140;
  };

  hosts.nixos.${hostName} = {
    system = "x86_64-linux";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (disko._.single-disk "/dev/nvme0n1")
      (k8s-cluster._.node hostName)
      disable-boost
      hardware._.amd
      otlp
      # keep-sorted end
    ];

    users.kstone = [ ];
  };
}
