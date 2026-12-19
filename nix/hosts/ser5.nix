{ config, inputs, ... }:
let
  inherit (import ./_lib.nix { inherit inputs; }) mkNixosSystem;
  hostName = "ser5";
in
{
  k8sCluster.nodes.${hostName} = {
    address = "192.168.120.7/23";
    priority = 130;
  };

  flake.nixosConfigurations.${hostName} = mkNixosSystem {
    inherit hostName;
    system = "x86_64-linux";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (disko._.single-disk "/dev/nvme0n1")
      (k8s-cluster._.node hostName)
      hardware._.amd
      otlp
      # keep-sorted end
    ];

    users.kstone = [ ];
  };
}
