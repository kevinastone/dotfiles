{ config, ... }:
let
  aspects = config.flake.aspects;
  flakeLib = config.flake.lib;
  inherit (config.flake) overlays;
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

          nixpkgs.overlays = [
            overlays.all-killer-no-filler
            overlays.tiny-best-set
          ];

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
          filterJson = pkgs.writeText "retro-filter.json" (
            builtins.toJSON {
              minRating = 0.5;
              hideUnrated = true;
              excludeGenres = [
                # keep-sorted start
                "Adult"
                "Board"
                "Card"
                "Casino"
                "Educational"
                "Game Show"
                "Mahjong"
                "Poker"
                "Quiz"
                "Tabletop"
                "Trivia"
                "Utilities"
                # keep-sorted end
              ];
            }
          );
          curatedGamesJson =
            pkgs.runCommand "retro-curated-games.json"
              {
                nativeBuildInputs = [ pkgs.nushell ];
              }
              ''
                nu -c '
                  let tbs = open "${pkgs.tiny-best-set}/share/tiny-best-set/games.json"
                  let aknf = open "${pkgs.all-killer-no-filler}/share/all-killer-no-filler/games.json"
                  let custom_raw = open "${./lists.yaml}"
                  let custom = (
                    $custom_raw
                    | transpose sys titles
                    | each {|row|
                        {
                          key: $row.sys
                          val: ($row.titles | each {|t| {name: $t rom: "" set: 32} })
                        }
                      }
                    | reduce -f {} {|it, acc| $acc | upsert $it.key $it.val }
                  )
                  let all_systems = (
                    ($tbs | columns)
                    | append ($aknf | columns)
                    | append ($custom | columns)
                    | uniq
                    | sort
                  )
                  let merged = (
                    $all_systems
                    | reduce -f {} {|sys, acc|
                        let entries = (
                          ($tbs | get --optional $sys | default [])
                          | append ($aknf | get --optional $sys | default [])
                          | append ($custom | get --optional $sys | default [])
                        )
                        $acc | upsert $sys $entries
                      }
                  )
                  $merged | to json --raw | save --force $env.out
                '
              '';
          retroManage = flakeLib.writeNuBin pkgs {
            name = "retro-manage";
            script = ./retro-manage/main.nu;
            libDir = ./retro-manage;
            completions = true;
            runtimeInputs = [
              pkgs.aria2
              pkgs.coreutils
              pkgs.igir
              pkgs.mame-tools
              pkgs.ripgrep
              pkgs.skyscraper
              pkgs.unzip
            ];
            env = {
              RETRO_CURATED_FILE = "${curatedGamesJson}";
              RETRO_CURATION_FILE = "${./curation.yaml}";
              RETRO_DATA_DIR = dataDirectory;
              RETRO_DATS_FILE = "${datsJson}";
              RETRO_FILTER_FILE = "${filterJson}";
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
