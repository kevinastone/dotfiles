{ config, inputs, ... }:
let
  inherit (import ./_lib.nix { inherit inputs; }) mkDarwinSystem;
in
{
  flake.darwinConfigurations."M1Max" = mkDarwinSystem {
    system = "aarch64-darwin";
    users.kstone = with config.flake.aspects; [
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
      home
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
      (homebrew._.casks [
        # keep-sorted start
        "autodesk-fusion"
        "hyperbackupexplorer"
        # keep-sorted end
      ])
    ];
  };
}
