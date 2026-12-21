{ config, inputs, ... }:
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

  flake.aspects.homebrew = {
    darwin =
      { config, ... }:
      {
        key = "nix/aspects/darwin/homebrew.nix";

        imports = [
          inputs.nix-homebrew.darwinModules.nix-homebrew
          {
            nix-homebrew = {
              # Install Homebrew under the default prefix
              enable = true;
              # User owning the Homebrew prefix
              user = config.system.primaryUser;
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
        };
      };

    provides = {
      cask = name: {
        includes = [ config.flake.aspects.homebrew ];
        darwin.homebrew.casks = [ name ];
      };
      casks = names: {
        includes = [ config.flake.aspects.homebrew ];
        darwin.homebrew.casks = names;
      };
      brew = name: {
        includes = [ config.flake.aspects.homebrew ];
        darwin.homebrew.brews = [ name ];
      };
      brews = names: {
        includes = [ config.flake.aspects.homebrew ];
        darwin.homebrew.brews = names;
      };
      mas = apps: {
        includes = [ config.flake.aspects.homebrew ];
        darwin.homebrew.masApps = apps;
      };
      tap = name: src: {
        includes = [ config.flake.aspects.homebrew ];
        darwin.nix-homebrew.taps.${name} = src;
      };
    };
  };
}
