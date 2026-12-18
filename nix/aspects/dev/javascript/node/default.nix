{
  flake.aspects.dev.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.nodejs ];
    };
}
