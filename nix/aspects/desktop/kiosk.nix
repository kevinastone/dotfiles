{ config, ... }:
{
  flake.aspects.kiosk.provides.for =
    {
      url,
      user ? null,
      reloadInterval ? null,
      extraFlags ? [ ],
    }:
    {
      includes = [
        (config.flake.aspects.cage._.run {
          inherit user;
          program =
            pkgs:
            pkgs.writeShellScript "kiosk-chromium" ''
              exec ${pkgs.chromium}/bin/chromium \
                --ozone-platform=wayland \
                --kiosk \
                --noerrdialogs \
                --disable-infobars \
                --disable-session-crashed-bubble \
                --disable-features=Translate \
                --autoplay-policy=no-user-gesture-required \
                ${pkgs.lib.escapeShellArgs extraFlags} \
                ${pkgs.lib.escapeShellArg url}
            '';
        })
      ];

      nixos =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        let
          interval = if builtins.isInt reloadInterval then "${toString reloadInterval}s" else reloadInterval;
        in
        {
          key = "nix/aspects/desktop/kiosk.nix#for";

          systemd.services.kiosk-reload = lib.mkIf (reloadInterval != null) {
            description = "Reload kiosk browser page";
            after = [ "cage-tty1.service" ];
            requisite = [ "cage-tty1.service" ];
            environment = {
              WAYLAND_DISPLAY = "wayland-0";
              XDG_RUNTIME_DIR = "/run/user/%U";
            };
            serviceConfig = {
              Type = "oneshot";
              User = config.services.cage.user;
              ExecStart = "${pkgs.wtype}/bin/wtype -k F5";
            };
          };

          systemd.timers.kiosk-reload = lib.mkIf (reloadInterval != null) {
            description = "Periodic kiosk browser reload";
            wantedBy = [ "timers.target" ];
            timerConfig = {
              OnActiveSec = interval;
              OnUnitActiveSec = interval;
            };
          };
        };
    };
}
