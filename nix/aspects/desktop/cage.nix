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
            program = if builtins.isFunction program then program pkgs else program;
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
        };
    };
}
