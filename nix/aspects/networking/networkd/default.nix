{ config, ... }:
{
  flake.aspects.networkd = {
    nixos = {
      key = "nix/aspects/networking/networkd/default.nix#nixos";

      networking = {
        useNetworkd = true;
        useDHCP = false;
      };

      services.resolved = {
        enable = true;
        settings.Resolve = {
          DNSSEC = "no";
          MulticastDNS = "yes";
        };
      };

      networking.firewall.allowedUDPPorts = [ 5353 ];

      systemd.network.networks."40-wired" = {
        matchConfig.Name = "en* eth*";
        networkConfig = {
          DHCP = "yes";
          MulticastDNS = true;
        };
        dhcpV4Config.RouteMetric = 512;
      };
    };

    # Fallback DHCP for wireless and other non-wired interfaces (lower priority than wired)
    provides.wireless = {
      includes = [ config.flake.aspects.networkd ];
      nixos = {
        key = "nix/aspects/networking/networkd/default.nix#wireless";

        systemd.network.networks."50-interfaces" = {
          matchConfig.Name = "*";
          networkConfig = {
            DHCP = "yes";
            MulticastDNS = true;
          };
          dhcpV4Config.RouteMetric = 1024;
        };
      };
    };
  };
}
