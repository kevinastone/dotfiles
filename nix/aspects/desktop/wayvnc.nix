{
  flake.aspects.wayvnc.nixos =
    { config, pkgs, ... }:
    {
      key = "nix/aspects/desktop/wayvnc.nix#nixos";

      assertions = [
        {
          assertion = config.services.cage.enable;
          message = "wayvnc aspect requires services.cage.enable (provides the Wayland session on wayland-0)";
        }
      ];

      environment.systemPackages = [ pkgs.wayvnc ];

      systemd.sockets.wayvnc = {
        description = "WayVNC server socket";
        wantedBy = [ "sockets.target" ];
        socketConfig = {
          ListenStream = "127.0.0.1:5900";
          Accept = false;
        };
      };

      systemd.services.wayvnc = {
        description = "WayVNC server for Cage Wayland session";
        requires = [
          "cage-tty1.service"
          "wayvnc.socket"
        ];
        after = [
          "cage-tty1.service"
          "wayvnc.socket"
        ];
        environment = {
          WAYLAND_DISPLAY = "wayland-0";
        };
        serviceConfig = {
          Type = "exec";
          User = config.services.cage.user;
          # %U in a system service expands to root (0), not User='s UID;
          # resolve the runtime UID dynamically so wayvnc finds cage's wayland-0 socket.
          ExecStart = pkgs.writeShellScript "wayvnc-start" ''
            export XDG_RUNTIME_DIR="/run/user/$(${pkgs.coreutils}/bin/id -u)"
            exec ${pkgs.wayvnc}/bin/wayvnc --gpu -x 3
          '';
        };
      };
    };
}
