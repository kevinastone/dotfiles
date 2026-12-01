{
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./ffmpeg.nix
    ./scripts
    ./transmission.nix
    ./vlc
    ./yt-dlp
  ];

  home.packages = with pkgs; [
    # keep-sorted start
    rename
    # keep-sorted end
  ];

  homebrew.casks = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
    # keep-sorted start
    "handbrake-app"
    "quicklook-video"
    # keep-sorted end
  ];
}
