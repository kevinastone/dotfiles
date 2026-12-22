{ config, ... }:
let
  aspects = config.flake.aspects;
  flakeLib = config.flake.lib;

  mkRetro =
    {
      user ? null,
      dataDirectory ? "/opt/retro",
    }:
    {
      includes = [
        aspects.bluetooth
        aspects.home
        aspects.pipewire
        (aspects.retro._.es-de._.for { inherit user dataDirectory; })
        (aspects.retro._.manage._.for { inherit user dataDirectory; })
        (aspects.retro._.retroarch._.for { inherit user dataDirectory; })
      ];

      nixos =
        { config, pkgs, ... }:
        {
          key = "nix/aspects/apps/retro/default.nix#for";

          environment.systemPackages = [ pkgs.linuxConsoleTools ];

          systemd.tmpfiles.rules = flakeLib.mkUserDirs config user [ dataDirectory ];
        };
    };
in
{
  flake.aspects.retro = mkRetro { } // {
    provides.for = mkRetro;
  };
}
