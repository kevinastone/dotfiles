{
  flake.aspects.chrome.homeManager =
    {
      config,
      lib,
      pkgs,
      hostPlatform,
      ...
    }:
    {
      programs.chromium = {
        enable = true;
        package = pkgs.google-chrome;
        # Avoid gnome-keyring unlock prompts on autologin Linux desktops (1Password handles credentials).
        commandLineArgs = lib.optionals hostPlatform.isLinux [ "--password-store=basic" ];
      };

      xdg = lib.mkIf hostPlatform.isLinux {
        mimeApps = {
          enable = true;
          defaultApplications = {
            "text/html" = "google-chrome.desktop";
            "x-scheme-handler/http" = "google-chrome.desktop";
            "x-scheme-handler/https" = "google-chrome.desktop";
            "x-scheme-handler/about" = "google-chrome.desktop";
            "x-scheme-handler/unknown" = "google-chrome.desktop";
          };
        };

        configFile."xfce4/helpers.rc" = lib.mkIf config.xfconf.enable {
          text = ''
            WebBrowser=google-chrome
          '';
        };
      };

      home.file."Library/Services" = lib.mkIf hostPlatform.isDarwin {
        source = ./services;
        recursive = true;
      };
    };
}
