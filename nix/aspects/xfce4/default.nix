{ config, ... }:
{
  flake.aspects.xfce4 = {
    nixos = {
      key = "nix/aspects/xfce4/default.nix#nixos";

      services.xserver = {
        enable = true;
        desktopManager.xfce.enable = true;
      };

      services.displayManager.defaultSession = "xfce";

      # Modern USB auto-mounting in Thunar (replaces pmount)
      services.gvfs.enable = true;
      services.udisks2.enable = true;
    };

    homeManager =
      { lib, hostPlatform, ... }:
      lib.mkIf hostPlatform.isLinux {
        xdg.configFile."xfce4/xfconf" = {
          source = ./xfconf;
          recursive = true;
        };
      };

    provides.autologin = {
      includes = [ config.flake.aspects.xfce4 ];
      nixos =
        { config, ... }:
        {
          key = "nix/aspects/xfce4/default.nix#autologin";

          services.displayManager.autoLogin = {
            enable = true;
            user = config.system.primaryUser;
          };
        };
    };
  };
}
