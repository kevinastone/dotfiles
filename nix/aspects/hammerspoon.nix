{ config, inputs, ... }:
{
  flake.aspects.hammerspoon = {
    includes = [ config.flake.aspects.homebrew ];

    darwin.homebrew.casks = [ "hammerspoon" ];

    homeManager =
      { lib, hostPlatform, ... }:
      lib.mkIf hostPlatform.isDarwin {
        home.file.".hammerspoon" = {
          source = inputs.self + "/hammerspoon";
          recursive = true;
        };
      };
  };
}
