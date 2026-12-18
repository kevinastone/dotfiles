{
  flake.aspects.spotify.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.spotify ];
    };
}
