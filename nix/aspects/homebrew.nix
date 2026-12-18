{ inputs, ... }:
{
  flake-file.inputs = {
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
  };

  flake.aspects.homebrew.darwin =
    { config, username, ... }:
    {
      key = "nix/aspects/homebrew.nix";

      imports = [
        inputs.nix-homebrew.darwinModules.nix-homebrew
        {
          nix-homebrew = {
            # Install Homebrew under the default prefix
            enable = true;
            # User owning the Homebrew prefix
            user = username;
            taps = {
              "homebrew/homebrew-core" = inputs.homebrew-core;
              "homebrew/homebrew-cask" = inputs.homebrew-cask;
            };
            mutableTaps = false;
            autoMigrate = true;
          };
        }
      ];

      homebrew = {
        enable = true;
        onActivation = {
          autoUpdate = false;
          cleanup = "zap";
          upgrade = true;
        };
        taps = map (name: {
          inherit name;
          trusted = true;
        }) (builtins.attrNames config.nix-homebrew.taps);
        brews = [ "mas" ];

        masApps = {
          "Wireguard" = 1451685025;
          "wBlock" = 6746388723;
        };
      };
    };
}
