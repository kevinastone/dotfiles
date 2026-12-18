{ config, inputs, ... }:
let
  inherit (import ./_lib.nix { inherit config inputs; }) mkDarwinSystem;
in
{
  flake.darwinConfigurations."M1Max" = mkDarwinSystem {
    system = "aarch64-darwin";
    aspects = with config.flake.aspects; [
      # keep-sorted start
      admin
      alfred
      cap
      catppuccin
      chrome
      dbdelve
      dev
      ghostty
      graphics
      hammerspoon
      icloud
      kya
      media
      onepassword
      spotify
      sublime
      tailscale
      wblock
      wireguard
      zed
      # keep-sorted end
    ];
    modules = [
      {
        # Custom homebrew casks for this machine
        homebrew.casks = [
          # keep-sorted start
          "autodesk-fusion"
          "hyperbackupexplorer"
          # keep-sorted end
        ];
      }
    ];
  };
}
