{ config, inputs, ... }:
let
  inherit (import ./_lib.nix { inherit inputs; }) mkNixosSystem;
in
{
  k8sCluster.nodes.ser5max = {
    address = "192.168.120.6/23";
    priority = 140;
  };

  flake.nixosConfigurations.ser5max = mkNixosSystem {
    system = "x86_64-linux";
    hostName = "ser5max";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (disko._.single-disk "/dev/nvme0n1")
      (k8s-cluster._.node "ser5max")
      disable-boost
      hardware._.amd
      otlp
      # keep-sorted end
    ];

    users.kstone = [ ];
  };
}
