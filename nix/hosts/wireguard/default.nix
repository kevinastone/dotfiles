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

  flake.nixosConfigurations.${hostName} = mkNixosSystem {
    inherit hostName;
    system = "aarch64-linux";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (vpn._.server { sopsFile = ./wireguard.sops.yaml; })
      hardware._.ec2
      # keep-sorted end
    ];

    users.kstone = [ ];

    modules = [
      {
        # Public internet-facing EC2 instance (t4g.nano): allow only SSH (22) and WireGuard (51820/udp)
        networking.firewall.enable = true;

        # Compressed RAM swap for 512 MB t4g.nano
        zramSwap.enable = true;
      }
    ];
  };
}
