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
          { config, lib, ... }:
          let
            homeDir = config.users.users.${config.system.primaryUser}.home;
            resolvedPath =
              if path == "~" then
                homeDir
              else if lib.hasPrefix "~/" path then
                "${homeDir}/${lib.removePrefix "~/" path}"
              else
                path;
          in
          {
            services.samba.settings.${name} = {
              path = resolvedPath;
              "read only" = if readOnly then "yes" else "no";
              "guest ok" = if guestOk then "yes" else "no";
            }
            // lib.optionalAttrs (comment != "") { inherit comment; };
          };
      };
  };
}
