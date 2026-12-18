{
  flake.aspects.xfce4.homeManager =
    { lib, hostPlatform, ... }:
    lib.mkIf hostPlatform.isLinux {
      xdg.configFile."xfce4/xfconf" = {
        source = ./xfconf;
        recursive = true;
      };
    };
}
