{ config, inputs, ... }:
let
  inherit (import ../_lib.nix { inherit inputs; }) mkNixosSystem;
  hostName = "wireguard";
in
{
  vpn.peers.${hostName} = {
    address = "10.200.31.2";
    publicKey = "r995tVs36NJ9BDVobhoX+oynYCrdY+mieVR7xJt6hS4=";
  };

  deploy.targetHosts.${hostName} = "wireguard.kevinastone.com";

  colmena.hosts.${hostName} = {
    tags = [ "vpn" ];
  };

  flake.nixosConfigurations.${hostName} = mkNixosSystem {
    inherit hostName;
    system = "x86_64-linux";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (disko._.single-disk "/dev/sda")
      (vpn._.server { sopsFile = ./wireguard.sops.yaml; })
      hardware._.gce
      # keep-sorted end
    ];

    users.kstone = [ ];

    modules = [
      {
        # Public internet-facing GCE instance (e2-micro): allow only SSH (22) and WireGuard (51820/udp)
        networking.firewall.enable = true;

        # Lean headless appliance: skip manpages/docs and add zram swap for 1 GiB e2-micro
        documentation.enable = false;
        zramSwap.enable = true;
      }
    ];
  };
}
