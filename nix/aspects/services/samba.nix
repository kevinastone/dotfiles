let
  base = {
    nixos =
      { config, ... }:
      {
        key = "nix/aspects/services/samba.nix#base";

        services.samba = {
          enable = true;
          openFirewall = true;
          settings.global = {
            workgroup = "WORKGROUP";
            "server role" = "standalone server";
            "map to guest" = "bad user";
            "guest account" = config.system.primaryUser;
          };
        };

        services.samba-wsdd = {
          enable = true;
          openFirewall = true;
        };
      };
  };
in
{
  flake.aspects.samba = base // {
    provides.share =
      {
        name,
        path,
        comment ? "",
        readOnly ? true,
        guestOk ? false,
      }:
      {
        includes = [ base ];
        nixos =
          { lib, ... }:
          {
            services.samba.settings.${name} = {
              inherit path;
              "read only" = if readOnly then "yes" else "no";
              "guest ok" = if guestOk then "yes" else "no";
            }
            // lib.optionalAttrs (comment != "") { inherit comment; };
          };
      };
  };
}
