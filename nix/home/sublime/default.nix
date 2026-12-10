{
  lib,
  pkgs,
  hostPlatform,
  ...
}:
let
  preferencesPath =
    if hostPlatform.isDarwin then
      "Library/Application Support/Sublime Text"
    else
      ".config/sublime-text";
in
{
  config = lib.mkMerge [
    {
      # Rely on sublime to merge configuration from other Packages
      home.file."${preferencesPath}/Packages/Declarative/Preferences.sublime-settings".source =
        ./Preferences.sublime-settings;

      home.file."${preferencesPath}/Packages/User" = {
        source = ./User;
        recursive = true;
      };
    }
    (lib.optionalAttrs hostPlatform.isDarwin {
      homebrew.casks = [ "sublime-text" ];
    })
    (lib.optionalAttrs hostPlatform.isLinux {
      home.packages = [ pkgs.sublime4 ];
    })
  ];
}
