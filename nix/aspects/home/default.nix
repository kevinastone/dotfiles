{ config, inputs, ... }:
let
  hmSettings = {
    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
    };
  };
in
{
  flake-file.inputs = {
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  flake.aspects.home = {
    includes = [ config.flake.aspects.nixvim ];

    darwin = {
      key = "nix/aspects/home/default.nix#darwin";
      imports = [
        inputs.home-manager.darwinModules.home-manager
        hmSettings
      ];
    };

    nixos = {
      key = "nix/aspects/home/default.nix#nixos";
      imports = [
        inputs.home-manager.nixosModules.home-manager
        hmSettings
      ];
    };

    homeManager = {
      imports = [
        inputs.nix-index-database.homeModules.default
      ];

      home.stateVersion = "26.05"; # Please read the comment before changing.

      xdg.enable = true;
      home.preferXdgDirectories = true;

      # Let Home Manager install and manage itself.
      programs.home-manager.enable = true;
      programs.nix-index.enable = true;
    };
  };
}
