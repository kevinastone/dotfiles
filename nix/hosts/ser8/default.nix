{ config, inputs, ... }:
let
  inherit (import ../_lib.nix { inherit inputs; }) mkNixosSystem;
  hostName = "ser8";
in
{
  k8sCluster.nodes.${hostName} = {
    address = "192.168.120.8/23";
    priority = 150;
  };

  vpn.peers.${hostName} = {
    address = "10.200.31.12";
    publicKey = "TAvyulV58VWo9GiK/qA7DvqgSuZ44FDY2r9EdwUFtEc=";
  };

  otlp.proxyAddress = config.vpn.peers.${hostName}.address;

  flake.nixosConfigurations.${hostName} = mkNixosSystem {
    inherit hostName;
    system = "x86_64-linux";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (disko._.single-disk "/dev/nvme0n1")
      (k8s-cluster._.node hostName)
      hardware._.amd
      otlp
      otlp._.proxy
      # keep-sorted end
      (vpn._.client {
        name = hostName;
        sopsFile = ./wireguard.sops.yaml;
      })
    ];

    users.kstone = [ ];
  };
}
