let
  mkPrintServer =
    {
      drivers ? [ ],
    }:
    {
      nixos =
        {
          config,
          lib,
          pkgs,
          ...
        }:
        {
          key = "nix/aspects/services/print-server.nix#nixos";

          services.printing = {
            enable = true;
            listenAddresses = [ "*:631" ];
            allowFrom = [ "all" ];
            browsing = true;
            defaultShared = true;
            webInterface = true;
            openFirewall = true;
            drivers = [
              pkgs.gutenprint
            ]
            ++ (if builtins.isFunction drivers then drivers pkgs else drivers);
            extraConf = ''
              ServerAlias *
            '';
          };

          # Avahi handles DNS-SD printer advertisement (AirPrint / IPP Everywhere)
          services.avahi = {
            enable = true;
            nssmdns4 = true;
            openFirewall = true;
            settings.publish = {
              disable-publishing = false;
              disable-user-service-publishing = false;
              publish-addresses = true;
            };
          };

          # Avoid UDP 5353 conflict between systemd-resolved and Avahi
          services.resolved.settings.Resolve.MulticastDNS = lib.mkForce "no";

          users.users.${config.system.primaryUser}.extraGroups = [ "lpadmin" ];
        };
    };
in
{
  flake.aspects.print-server = mkPrintServer { } // {
    provides.for = mkPrintServer;
  };
}
