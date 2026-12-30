{ config, ... }:
let
  hostName = "sprite";
in
{
  vpn.peers.${hostName} = {
    address = "10.200.31.10";
    publicKey = "LXLm67LB2mplnC11JuhqOcBjkix9KD9OdiKFIDjoqVo=";
    enableJumpTargetHost = true;
  };

  colmena.hosts.${hostName}.tags = [ "parents" ];

  hosts.nixos.${hostName} = {
    system = "x86_64-linux";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (disko._.single-disk "/dev/nvme0n1")
      backup._.timer
      hardware._.intel
      otlp._.tunnel
      plymouth
      wayvnc
      wifi
      # keep-sorted end
      (backup._.for {
        path = "/opt/retro";
        excludes = [
          "/media/**"
          "/roms/*.bak/**"
          "/roms/*.clean/**"
        ];
      })
      (vpn._.client {
        name = hostName;
        sopsFile = ./wireguard.sops.yaml;
      })
    ];

    modules = [
      {
        networking.firewall.enable = true;
        systemd.settings.Manager = {
          RebootWatchdogSec = "2m";
          RuntimeWatchdogSec = "30s";
        };
        time.timeZone = "America/Chicago";
      }
    ];

    users.kstone = [
      config.flake.aspects.retro
    ];
  };
}
