{ config, inputs, ... }:
{
  flake-file.inputs.plasma-manager = {
    url = "github:nix-community/plasma-manager";
    inputs = {
      nixpkgs.follows = "nixpkgs";
      home-manager.follows = "home-manager";
    };
  };

  flake.aspects.plasma = {
    nixos = {
      key = "nix/aspects/desktop/plasma.nix#nixos";

      services.displayManager = {
        sddm = {
          enable = true;
          wayland.enable = true;
        };
        defaultSession = "plasma";
      };

      services.desktopManager.plasma6.enable = true;
    };

    homeManager =
      { lib, hostPlatform, ... }:
      {
        key = "nix/aspects/desktop/plasma.nix#homeManager";
        imports = [ inputs.plasma-manager.homeModules.plasma-manager ];

        programs.plasma = lib.mkIf hostPlatform.isLinux {
          enable = true;
          workspace.lookAndFeel = "org.kde.breezedark.desktop";
          input.keyboard.numlockOnStartup = "off";
        };
      };

    provides.autologin = {
      includes = [ config.flake.aspects.plasma ];
      nixos =
        { config, ... }:
        {
          key = "nix/aspects/desktop/plasma.nix#autologin";

          services.displayManager.autoLogin = {
            enable = true;
            user = config.system.primaryUser;
          };
        };

      homeManager =
        { lib, hostPlatform, ... }:
        lib.mkIf hostPlatform.isLinux {
          # Autologin hosts (e.g. workshop/CNC) shouldn't lock to a password prompt on idle.
          programs.plasma.kscreenlocker = {
            autoLock = false;
            lockOnResume = false;
          };
        };
    };
  };
}
