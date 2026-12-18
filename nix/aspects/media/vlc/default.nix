{ config, ... }:
{
  flake.aspects.media = {
    includes = [
      (config.flake.aspects.file-associations._.forApp "org.videolan.vlc" [
        # keep-sorted start
        "avi"
        "flv"
        "mkv"
        "mov"
        "mp4"
        "wmv"
        # keep-sorted end
      ])
    ];

    homeManager =
      {
        pkgs,
        hostPlatform,
        ...
      }:
      if hostPlatform.isDarwin then
        {
          home.packages = [ pkgs.vlc-bin ];
          home.file."Library/Preferences/org.videolan.vlc/vlcrc".source = ./vlcrc;

          targets.darwin.defaults."org.videolan.vlc" = {
            SUEnableAutomaticChecks = false;
            NSRecentDocumentsLimit = 0;
          };
        }
      else if hostPlatform.isLinux then
        {
          home.packages = [ pkgs.vlc ];
          xdg.configFile."vlc/vlcrc".source = ./vlcrc;
        }
      else
        throw "Unsupported platform for VLC: ${hostPlatform.system}";
  };
}
