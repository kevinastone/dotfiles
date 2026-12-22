{ config, ... }:
let
  flakeLib = config.flake.lib;

  mkManage =
    {
      user ? null,
      dataDirectory ? "/opt/retro",
    }:
    {
      nixos =
        { config, pkgs, ... }:
        let
          retroManage = flakeLib.writeNuBin pkgs {
            script = ./retro-manage.nu;
            runtimeInputs = [
              pkgs.coreutils
              pkgs.igir
              pkgs.mame-tools
              pkgs.skyscraper
            ];
            env.RETRO_DATA_DIR = dataDirectory;
          };
        in
        {
          key = "nix/aspects/apps/retro/manage.nix#nixos";

          environment.systemPackages = [
            pkgs.igir
            pkgs.mame-tools
            pkgs.skyscraper
            retroManage
          ];

          systemd.tmpfiles.rules = flakeLib.mkUserDirs config user [ "${dataDirectory}/dats" ];
        };
    };
in
{
  flake.aspects.retro.provides.manage = mkManage { } // {
    provides.for = mkManage;
  };
}
