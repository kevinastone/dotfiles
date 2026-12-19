{ config, ... }:
let
  bucket = "backup:kevinastone-backup";
in
{
  flake.aspects.backup.provides = {
    for =
      {
        path,
        prefix ? null,
        includes ? [ ],
        user ? null,
        name ? "rclone",
      }:
      {
        includes = [
          (config.flake.aspects.rclone._.sync {
            inherit
              includes
              name
              path
              user
              ;
            sopsFile = ./backup.sops.yaml;
            remote = cfg: "${bucket}/${if prefix != null then prefix else cfg.networking.hostName}";
          })
        ];
      };

    timer = {
      includes = [ config.flake.aspects.rclone._.timer ];
      provides.for = args: {
        includes = [ (config.flake.aspects.rclone._.timer._.for args) ];
      };
    };
  };
}
