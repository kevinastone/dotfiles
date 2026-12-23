let
  mkTimer =
    {
      name ? "rclone",
      schedule ? "daily",
      user ? null,
    }:
    {
      nixos =
        { config, lib, ... }:
        let
          resolvedUser = if user != null then user else config.system.primaryUser;
        in
        {
          assertions = [
            {
              assertion = lib.any (p: (p.name or "") == "${name}-backup") config.environment.systemPackages;
              message = "rclone timer '${name}-backup' requires a matching rclone._.sync with name = \"${name}\"";
            }
          ];

          systemd.services."${name}-backup" = {
            description = "Rclone backup (${name})";
            after = [ "network-online.target" ];
            wants = [ "network-online.target" ];
            serviceConfig = {
              Type = "oneshot";
              User = resolvedUser;
              ExecStart = "/run/current-system/sw/bin/${name}-backup";
            };
          };

          systemd.timers."${name}-backup" = {
            description = "Periodic rclone backup (${name})";
            wantedBy = [ "timers.target" ];
            timerConfig = {
              OnCalendar = schedule;
              Persistent = true;
              RandomizedDelaySec = "15m";
            };
          };
        };
    };
in
{
  flake.aspects.rclone.provides = {
    sync =
      {
        remote,
        path,
        configFile,
        name ? "rclone",
        includes ? [ ],
        excludes ? [ ],
        transfers ? 32,
      }:
      {
        nixos =
          {
            config,
            lib,
            pkgs,
            ...
          }:
          let
            resolvedConfig = if builtins.isFunction configFile then configFile config else configFile;
            resolvedRemote = if builtins.isFunction remote then remote config else remote;
            includeFlags = lib.concatMapStringsSep " " (
              pattern: "--include ${lib.escapeShellArg pattern}"
            ) includes;
            excludeFlags = lib.concatMapStringsSep " " (
              pattern: "--exclude ${lib.escapeShellArg pattern}"
            ) excludes;
            filterFlags = lib.concatStringsSep " " (
              lib.filter (s: s != "") [
                includeFlags
                excludeFlags
              ]
            );

            mkSyncScript =
              scriptName: src: dst:
              pkgs.writeShellScriptBin scriptName ''
                set -euo pipefail
                export RCLONE_CONFIG=${lib.escapeShellArg resolvedConfig}
                export RCLONE_LOG_LEVEL=INFO
                export RCLONE_TRANSFERS=${toString transfers}
                if [ -t 1 ]; then
                  export RCLONE_PROGRESS=true
                fi
                exec ${pkgs.rclone}/bin/rclone sync \
                  ${lib.escapeShellArg src} \
                  ${lib.escapeShellArg dst} \
                  --copy-links ${filterFlags} "$@"
              '';
          in
          {
            environment.systemPackages = [
              pkgs.rclone
              (mkSyncScript "${name}-backup" path resolvedRemote)
              (mkSyncScript "${name}-restore" resolvedRemote path)
            ];
          };
      };

    timer = mkTimer { } // {
      provides.for = mkTimer;
    };
  };
}
