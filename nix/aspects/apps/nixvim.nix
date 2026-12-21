{ inputs, ... }:
{
  flake-file.inputs.nixvim = {
    url = "github:nix-community/nixvim";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.aspects.nixvim.homeManager = {
    key = "nix/aspects/apps/nixvim.nix";

    imports = [
      inputs.nixvim.homeModules.nixvim
    ];

    programs.nixvim = {
      enable = true;
      defaultEditor = true;
      viAlias = true;
      vimAlias = true;
      vimdiffAlias = true;
      withRuby = false;
      withPython3 = false;
      nixpkgs.useGlobalPackages = true;
      version.enableNixpkgsReleaseCheck = false;
    };
  };
}
