{ config, inputs, ... }:
let
  inherit (import ./_lib.nix { inherit inputs; }) mkNixosSystem;
in
{
  k8sCluster.nodes.ser8 = {
    address = "192.168.120.8/23";
    priority = 150;
  };

  flake.nixosConfigurations.ser8 = mkNixosSystem {
    system = "x86_64-linux";
    hostName = "ser8";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (disko._.single-disk "/dev/nvme0n1")
      (k8s-cluster._.node "ser8")
      hardware._.amd
      otlp
      # keep-sorted end
    ];

    users.kstone = [ ];
  };
}
