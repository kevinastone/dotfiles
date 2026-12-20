{ config, inputs, ... }:
let
  inherit (import ../_lib.nix { inherit inputs; }) mkNixosSystem;
  hostName = "sprite";
in
{
  vpn.peers.${hostName} = {
    address = "10.200.31.10";
    publicKey = "LXLm67LB2mplnC11JuhqOcBjkix9KD9OdiKFIDjoqVo=";
  };

  colmena.hosts.${hostName}.tags = [ "parents" ];

  flake.nixosConfigurations.${hostName} = mkNixosSystem {
    inherit hostName;
    system = "x86_64-linux";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (disko._.single-disk "/dev/nvme0n1")
      hardware._.intel
      networkd
      otlp._.tunnel
      wayvnc
      wifi
      # keep-sorted end
      (backup._.for {
        prefix = "arcade";
        path = "/opt/roms";
      })
      (vpn._.client {
        name = hostName;
        sopsFile = ./wireguard.sops.yaml;
      })
    ];

    modules = [
      {
        networking.firewall.enable = true;
        time.timeZone = "America/Chicago";
      }
    ];

    users.kstone = [
      config.flake.aspects.retro
    ];
  };
}
