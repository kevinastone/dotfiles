{ config, ... }:
{
  hosts.darwin.M1Max = {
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
