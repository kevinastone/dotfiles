{ config, inputs, ... }:
{
  flake-file.inputs.nix-index-database = {
    url = "github:nix-community/nix-index-database";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.aspects.home = {
    includes = [ config.flake.aspects.nixvim ];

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
