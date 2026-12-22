{ config, ... }:
let
  flakeLib = config.flake.lib;
  mkSystems = import ./_systems.nix;

  mkManage =
    {
      user ? null,
      dataDirectory ? "/opt/retro",
    }:
    {
      nixos =
        { config, pkgs, ... }:
        let
          datsJson = pkgs.writeText "retro-dats.json" (
            builtins.toJSON (
              builtins.listToAttrs (
                map (sys: {
                  inherit (sys) name;
                  value = sys.dat;
                }) (builtins.filter (sys: sys ? dat) (mkSystems pkgs))
              )
            )
          );
          retroManage = flakeLib.writeNuBin pkgs {
            script = ./retro-manage.nu;
            runtimeInputs = [
              pkgs.coreutils
              pkgs.igir
              pkgs.mame-tools
              pkgs.skyscraper
            ];
            env = {
              RETRO_DATA_DIR = dataDirectory;
              RETRO_DATS_FILE = "${datsJson}";
            };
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
