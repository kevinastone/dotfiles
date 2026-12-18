{ config, pkgs, ... }:
{
  # Enable alternative shell support in nix-darwin.
  programs.fish.enable = true;
  environment.shells = [
    pkgs.fish
  ];

  # Declare the user that will be running `nix-darwin`.
  users.users.${config.system.primaryUser} = {
    shell = pkgs.fish;
  };
}
