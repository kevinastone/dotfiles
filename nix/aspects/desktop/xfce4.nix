{ config, ... }:
{
  flake.aspects.xfce4 = {
    nixos = {
      key = "nix/aspects/desktop/xfce4.nix#nixos";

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
        xfconf = {
          enable = true;
          settings = {
            keyboards = {
              "Default/Numlock" = false;
            };
            xfce4-keyboard-shortcuts = {
              "xfwm4/custom/<Primary><Alt>Left" = "tile_left_key";
              "xfwm4/custom/<Primary><Alt>Right" = "tile_right_key";
              "xfwm4/custom/<Primary><Super>Left" = "left_workspace_key";
              "xfwm4/custom/<Primary><Super>Right" = "right_workspace_key";
            };
          };
        };
      };

    provides.autologin = {
      includes = [ config.flake.aspects.xfce4 ];
      nixos =
        { config, ... }:
        {
          key = "nix/aspects/desktop/xfce4.nix#autologin";

          services.displayManager.autoLogin = {
            enable = true;
            user = config.system.primaryUser;
          };

          # Autologin hosts (e.g. workshop/CNC) shouldn't lock to a password prompt on idle.
          services.xserver.desktopManager.xfce.enableScreensaver = false;
        };

      homeManager =
        { lib, hostPlatform, ... }:
        lib.mkIf hostPlatform.isLinux {
          xfconf.settings.xfce4-power-manager = {
            "xfce4-power-manager/lock-screen-suspend-hibernate" = false;
          };
        };
    };
  };
}
