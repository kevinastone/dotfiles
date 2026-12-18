{
  flake.aspects.home.homeManager =
    {
      lib,
      pkgs,
      hostPlatform,
      ...
    }:
    {
      home.packages = lib.optionals hostPlatform.isDarwin [ pkgs.the-unarchiver ];
    };
}
