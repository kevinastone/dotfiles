{
  flake.aspects.cage.provides.run =
    {
      program,
      user ? null,
      extraArguments ? [
        "-d"
        "-s"
      ],
      environment ? { },
    }:
    {
      nixos =
        { config, pkgs, ... }:
        let
          resolvedUser = if user != null then user else config.system.primaryUser;
          resolvedProgram = if builtins.isFunction program then program pkgs else program;
          # Clear capabilities leaked by pam_systemd across setuid so bwrap-wrapped
          # apps (e.g. AppImages like es-de) don't abort with "Unexpected capabilities".
          wrappedProgram = pkgs.writeShellScript "cage-program" ''
            exec ${pkgs.util-linux}/bin/setpriv --inh-caps -all --ambient-caps -all -- ${resolvedProgram} "$@"
          '';
        in
        {
          key = "nix/aspects/desktop/cage.nix#run";

          hardware.graphics.enable = true;

          users.users.${resolvedUser}.extraGroups = [
            "input"
            "render"
            "video"
          ];

          services.cage = {
            enable = true;
            inherit extraArguments;
            user = resolvedUser;
            program = wrappedProgram;
            environment = {
              XDG_CURRENT_DESKTOP = "Cage";
              XDG_SESSION_TYPE = "wayland";
            }
            // environment;
            restartIfChanged = true;
          };

          systemd.services."cage-tty1".serviceConfig = {
            Restart = "always";
            RestartSec = 2;
          };

          # Mask getty/autovt on tty1 so systemd-logind doesn't spawn a getty
          # while cage-tty1 is restarting during switch-to-configuration (which
          # conflicts with cage-tty1 and immediately kills it).
          systemd.services."getty@tty1".enable = false;
          systemd.services."autovt@tty1".enable = false;
        };
    };
}
