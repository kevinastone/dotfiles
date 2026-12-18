{
  flake.aspects.media.homeManager =
    { pkgs, ... }:
    {
      home.packages = [
        (pkgs.yt-dlp.override {
          withAlias = true;
        })
      ];

      xdg.configFile."yt-dlp/config".source = ./config;
    };
}
