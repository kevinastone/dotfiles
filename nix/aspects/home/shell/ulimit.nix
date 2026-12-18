{
  flake.aspects.home.homeManager =
    { lib, hostPlatform, ... }:
    {
      programs.fish.shellInit = lib.mkIf hostPlatform.isDarwin ''
        ulimit -n 10000
      '';
    };
}
