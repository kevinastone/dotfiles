{
  flake.aspects.x.homeManager =
    { lib, hostPlatform, ... }:
    lib.mkIf hostPlatform.isLinux {
      home.file.".Xmodmap".source = ./Xmodmap;
    };
}
