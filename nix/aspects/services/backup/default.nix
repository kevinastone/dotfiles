{ config, ... }:
let
  remoteName = "backup";
  bucket = "kevinastone-backup";
in
{
  flake.aspects.backup.provides = {
    for =
      {
        path,
        prefix ? null,
        includes ? [ ],
        excludes ? [ ],
        user ? null,
        name ? "rclone",
      }:
      {
        includes = [
          config.flake.aspects.sops
          (config.flake.aspects.rclone._.sync {
            inherit
              excludes
              includes
              name
              path
              ;
            configFile = cfg: cfg.sops.templates."rclone.conf".path;
            remote =
              cfg: "${remoteName}:${bucket}/${if prefix != null then prefix else cfg.networking.hostName}";
          })
        ];

        nixos =
          { config, ... }:
          let
            resolvedUser = if user != null then user else config.system.primaryUser;
          in
          {
            key = "nix/aspects/services/backup/default.nix#secret";

            sops.secrets.rclone_remote.sopsFile = ./backup.sops.yaml;

            sops.templates."rclone.conf" = {
              owner = resolvedUser;
              content = ''
                [${remoteName}]
                ${config.sops.placeholder.rclone_remote}
              '';
            };
          };
      };

    timer = {
      includes = [ config.flake.aspects.rclone._.timer ];
      provides.for = args: {
        includes = [ (config.flake.aspects.rclone._.timer._.for args) ];
      };
    };
  };
}
