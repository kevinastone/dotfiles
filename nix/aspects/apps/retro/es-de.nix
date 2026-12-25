{ config, lib, ... }:
let
  aspects = config.flake.aspects;
  flakeLib = config.flake.lib;
  mkSystems = import ./_systems.nix;

  withUpper =
    exts:
    lib.concatMap (e: [
      e
      (lib.toUpper e)
    ]) exts;

  mkEsSettings =
    pkgs: settings:
    let
      renderEntry =
        name: value:
        if builtins.isBool value then
          ''<bool name="${name}" value="${lib.boolToString value}" />''
        else if builtins.isInt value then
          ''<int name="${name}" value="${toString value}" />''
        else
          ''<string name="${name}" value="${lib.escapeXML value}" />'';
    in
    pkgs.writeText "es_settings.xml" (
      ''
        <?xml version="1.0"?>
      ''
      + lib.concatStringsSep "\n" (lib.mapAttrsToList renderEntry settings)
      + "\n"
    );

  mkEsSystems =
    pkgs: sysList:
    (pkgs.formats.xml { }).generate "es_systems.xml" {
      systemList.system = map (sys: {
        inherit (sys) name fullname;
        path = sys.path or "%ROMPATH%/${sys.name}";
        platform = sys.platform or sys.name;
        theme = sys.theme or sys.name;
        extension = lib.concatStringsSep " " (withUpper sys.extensions);
        command = map (core: {
          "@label" = core.label;
          "#text" = "%EMULATOR_RETROARCH% -L %CORE_RETROARCH%/${core.so}_libretro.so %ROM%";
        }) sys.cores;
      }) sysList;
    };

  mkEsDe =
    {
      user ? null,
      dataDirectory ? "/opt/retro",
    }:
    {
      includes = [
        (aspects.cage._.run {
          inherit user;
          program = pkgs: "${pkgs.es-de}/bin/es-de";
          environment.SDL_VIDEODRIVER = "wayland";
        })
      ];

      nixos =
        { config, pkgs, ... }:
        {
          key = "nix/aspects/apps/retro/es-de.nix#nixos";

          environment.systemPackages = [ pkgs.es-de ];

          systemd.tmpfiles.rules = flakeLib.mkUserDirs config user [
            "${dataDirectory}/gamelists"
            "${dataDirectory}/media"
            "${dataDirectory}/roms"
          ];
        };

      homeManager =
        { config, pkgs, ... }:
        let
          settings = mkEsSettings pkgs {
            # keep-sorted start
            ApplicationUpdaterFrequency = "never";
            CollectionSystemsAuto = "favorites,recent";
            CreatePlaceholderSystemDirectories = false;
            MediaDirectory = "${dataDirectory}/media";
            MediaViewerVideoAudio = false;
            ROMDirectory = "${dataDirectory}/roms";
            ScreensaverType = "slideshow";
            ScreensaverVideoAudio = false;
            ShowHiddenFiles = true;
            ShowHiddenGames = false;
            ShowQuitMenu = true;
            Theme = "linear-es-de";
            ThemeVariant = "textlistWithVideos";
            ViewsVideoAudio = false;
            # keep-sorted end
          };
          systems = mkEsSystems pkgs (mkSystems pkgs);
        in
        {
          home.file = {
            "ES-DE/controllers/es_controller_mappings.cfg".source = ./es_controller_mappings.cfg;
            "ES-DE/custom_systems/es_systems.xml".source = systems;
            "ES-DE/gamelists".source = config.lib.file.mkOutOfStoreSymlink "${dataDirectory}/gamelists";
            "ES-DE/settings/es_settings.xml".source = settings;
          };
        };
    };
in
{
  flake.aspects.retro.provides.es-de = mkEsDe { } // {
    provides.for = mkEsDe;
  };
}
