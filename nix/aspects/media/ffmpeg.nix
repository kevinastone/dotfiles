{
  flake.aspects.media.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.ffmpeg ];
    };
}
