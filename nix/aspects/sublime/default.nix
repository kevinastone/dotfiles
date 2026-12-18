{ config, ... }:
{
  flake.aspects.sublime = {
    includes = [ config.flake.aspects.homebrew ];

    darwin.homebrew.casks = [ "sublime-text" ];

    homeManager =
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
        # Rely on sublime to merge configuration from other Packages
        home.file."${preferencesPath}/Packages/Declarative/Preferences.sublime-settings".source =
          ./Preferences.sublime-settings;

        home.file."${preferencesPath}/Packages/User" = {
          source = ./User;
          recursive = true;
        };

        home.packages = lib.optionals hostPlatform.isLinux [ pkgs.sublime4 ];
      };
  };
}
