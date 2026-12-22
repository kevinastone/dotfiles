{
  lib,
  pkgs,
  dataDirectory,
  systems,
}:
let
  withUpper =
    exts:
    lib.concatMap (e: [
      e
      (lib.toUpper e)
    ]) exts;

  mkEsSettings =
    settings:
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
    sysList:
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
in
{
  settings = mkEsSettings {
    # keep-sorted start
    ApplicationUpdaterFrequency = "never";
    CollectionSystemsAuto = "favorites,recent";
    CreatePlaceholderSystemDirectories = false;
    MediaDirectory = "${dataDirectory}/media";
    MediaViewerVideoAudio = false;
    ROMDirectory = "${dataDirectory}/roms";
    ScreensaverVideoAudio = false;
    ShowHiddenFiles = true;
    ShowHiddenGames = true;
    Theme = "linear-es-de";
    ThemeVariant = "textlistWithVideos";
    ViewsVideoAudio = false;
    # keep-sorted end
  };

  systems = mkEsSystems systems;
}
