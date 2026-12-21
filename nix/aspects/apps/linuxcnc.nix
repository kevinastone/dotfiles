{ config, ... }:
let
  inherit (config.flake) overlays;
in
{
  flake.aspects.linuxcnc = {
    includes = [ config.flake.aspects.realtime ];

    nixos =
      { pkgs, ... }:
      {
        key = "nix/aspects/apps/linuxcnc.nix#nixos";

        nixpkgs.overlays = [
          overlays.linuxcnc
          overlays.mesaflash
        ];

        environment.systemPackages = with pkgs; [
          linuxcnc
          mesaflash
        ];

        services.udev.packages = [ pkgs.linuxcnc ];

        security.wrappers.rtapi_app = {
          setuid = true;
          owner = "root";
          group = "root";
          source = "${pkgs.linuxcnc}/libexec/linuxcnc/rtapi_app";
        };
      };
  };
}
