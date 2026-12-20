{ inputs, ... }:
let
  nixSettings.nix.settings = {
    extra-substituters = [ "https://catppuccin.cachix.org" ];
    extra-trusted-public-keys = [
      "catppuccin.cachix.org-1:noG/4HkbhJb+lUAdKrph6LaozJvAeEEZj4N732IysmU="
    ];
  };
in
{
  flake-file = {
    inputs.catppuccin.url = "github:catppuccin/nix";
    nixConfig = nixSettings.nix.settings;
  };

  flake.aspects.catppuccin = {
    darwin = nixSettings // {
      key = "nix/aspects/catppuccin.nix#darwin";
    };
    nixos = nixSettings // {
      key = "nix/aspects/catppuccin.nix#nixos";
    };

    homeManager =
      {
        config,
        lib,
        options,
        ...
      }:
      {
        key = "nix/aspects/catppuccin.nix#homeManager";

        imports = [
          inputs.catppuccin.homeModules.catppuccin
        ];

        catppuccin = rec {
          enable = true;
          autoEnable = enable;
          flavor = "mocha";
        };

        programs = lib.optionalAttrs (options.programs ? nixvim) {
          nixvim.colorschemes.catppuccin = {
            enable = true;
            settings.flavour = config.catppuccin.flavor;
          };
        };
      };
  };
}
