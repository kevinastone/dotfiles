{
  flake.aspects.dev.homeManager =
    {
      lib,
      pkgs,
      hostPlatform,
      ...
    }:
    {
      home.packages = lib.optionals hostPlatform.isDarwin [ pkgs.container ];
    };
}
