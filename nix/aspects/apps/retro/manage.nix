{ config, ... }:
let
  aspects = config.flake.aspects;
  flakeLib = config.flake.lib;
  mkSystems = import ./_systems.nix;
  skyscraperConfigPath = "/run/secrets/rendered/skyscraper.ini";
  sourcesConfigPath = "/run/secrets/retro-sources.yaml";

  mkManage =
    {
      user ? null,
      dataDirectory ? "/opt/retro",
    }:
    {
      includes = [ aspects.sops ];

      nixos =
        { config, ... }:
        let
          resolvedUser = if user != null then user else config.system.primaryUser;
        in
        {
          key = "nix/aspects/apps/retro/manage.nix#nixos";

          sops.secrets = {
            screenscraper_creds.sopsFile = ./skyscraper.sops.yaml;
            retro_sources = {
              sopsFile = ./sources.sops.yaml;
              key = "";
              owner = resolvedUser;
              path = sourcesConfigPath;
            };
          };

          sops.templates."skyscraper.ini" = {
            owner = resolvedUser;
            path = skyscraperConfigPath;
            content = ''
              [screenscraper]
              userCreds="${config.sops.placeholder.screenscraper_creds}"
            '';
          };

          systemd.tmpfiles.rules = flakeLib.mkUserDirs config user [ "${dataDirectory}/dats" ];
        };

      homeManager =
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
          thumbnailsJson = pkgs.writeText "retro-thumbnails.json" (
            builtins.toJSON (
              builtins.listToAttrs (
                map (sys: {
                  inherit (sys) name;
                  value = sys.thumbnails;
                }) (builtins.filter (sys: sys ? thumbnails) (mkSystems pkgs))
              )
            )
          );
          retroManage = flakeLib.writeNuBin pkgs {
            name = "retro-manage";
            script = ./retro-manage/main.nu;
            libDir = ./retro-manage;
            runtimeInputs = [
              pkgs.aria2
              pkgs.coreutils
              pkgs.igir
              pkgs.mame-tools
              pkgs.skyscraper
            ];
            env = {
              RETRO_DATA_DIR = dataDirectory;
              RETRO_DATS_FILE = "${datsJson}";
              RETRO_THUMBNAILS_FILE = "${thumbnailsJson}";
            };
          };
        in
        {
          home.packages = [
            pkgs.aria2
            pkgs.igir
            pkgs.mame-tools
            pkgs.skyscraper
            retroManage
          ];

          home.file.".skyscraper/config.ini".source =
            config.lib.file.mkOutOfStoreSymlink skyscraperConfigPath;

          xdg.configFile."retro-manage/sources.yaml".source =
            config.lib.file.mkOutOfStoreSymlink sourcesConfigPath;
        };
    };
in
{
  flake.aspects.retro.provides.manage = mkManage { } // {
    provides.for = mkManage;
  };
}
