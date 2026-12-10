{
  lib,
  pkgs,
  hostPlatform,
  ...
}:
{
  imports = [
    ./ffmpeg.nix
    ./scripts
    ./vlc
    ./yt-dlp
  ]
  ++ lib.optionals hostPlatform.isDarwin [
    ./darwin
  ];

  home.packages = with pkgs; [
    # keep-sorted start
    rename
    # keep-sorted end
  ];
}
