{
  flake.aspects.home.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.xh ];
      home.shellAliases = {
        http = "xh";
        https = "xhs";
      };
    };
}
