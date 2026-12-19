{ config, inputs, ... }:
let
  inherit (import ./_lib.nix { inherit inputs; }) mkNixosSystem;
in
{
  k8sCluster.nodes.ser5 = {
    address = "192.168.120.7/23";
    priority = 130;
  };

  flake.nixosConfigurations.ser5 = mkNixosSystem {
    system = "x86_64-linux";
    hostName = "ser5";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (disko._.single-disk "/dev/nvme0n1")
      (k8s-cluster._.node "ser5")
      hardware._.amd
      otlp
      # keep-sorted end
    ];

    users.kstone = [ ];
  };
}
