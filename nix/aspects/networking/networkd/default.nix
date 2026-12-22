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

      # Don't block boot/deploys waiting for unplugged interfaces (e.g. wired NIC on Wi-Fi hosts)
      systemd.network.wait-online.anyInterface = true;

      systemd.network.networks."40-wired" = {
        matchConfig.Name = "en* eth*";
        networkConfig = {
          DHCP = "yes";
          MulticastDNS = true;
        };
        dhcpV4Config.RouteMetric = 512;
      };
    };

    # DHCP for wireless interfaces (lower priority than wired)
    provides.wireless = {
      includes = [ config.flake.aspects.networkd ];
      nixos = {
        key = "nix/aspects/networking/networkd/default.nix#wireless";

        systemd.network.networks."50-wireless" = {
          matchConfig.Type = "wlan";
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
