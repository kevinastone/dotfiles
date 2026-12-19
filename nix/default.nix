{ nixpkgs, pkgs, ... }:
{
  imports = [
    ./overlays
  ];

  # Pin flake registry and NIX_PATH to nixpkgs input to prevent redundant downloads
  nix.registry.nixpkgs.flake = nixpkgs;
  nix.nixPath = [ "nixpkgs=${nixpkgs}" ];

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    extra-substituters = [
      "https://kevinastone.cachix.org"
      "https://nix-community.cachix.org"
    ];
    extra-trusted-public-keys = [
      "kevinastone.cachix.org-1:Rnmvd26FdCXbx1GWztxCMOKJxi5224spods1EnL/yC8="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };

  nixpkgs.config = {
    allowUnfree = true;
  };

  nix.gc = {
    automatic = true;
    options = "--delete-older-than 30d";
  };

  nix.optimise.automatic = true;

  environment.systemPackages = with pkgs; [
    curl
    htop
    pstree
    tree
    vim
    watch
    wget
  ];

  environment.variables.EDITOR = "vim";
}
