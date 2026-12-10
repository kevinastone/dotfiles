{ lib, pkgs, ... }:
{
  home.packages = [ pkgs.vlc-bin ];

  home.file."Library/Preferences/org.videolan.vlc/vlcrc".source = ./vlcrc;

  file-associations = lib.genAttrs [
    # keep-sorted start
    "avi"
    "flv"
    "mkv"
    "mov"
    "mp4"
    "wmv"
    # keep-sorted end
  ] (_: "org.videolan.vlc");

  targets.darwin.defaults."org.videolan.vlc" = {
    SUEnableAutomaticChecks = false;
    NSRecentDocumentsLimit = 0;
  };
}
