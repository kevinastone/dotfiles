{ config, ... }:
{
  flake.aspects.access-point = {
    includes = [ config.flake.aspects.networkd ];

    nixos.systemd.network = {
      netdevs."10-bridge-br0".netdevConfig = {
        Name = "br0";
        Kind = "bridge";
      };

      networks = {
        "10-br0" = {
          matchConfig.Name = "br0";
          networkConfig.DHCP = "yes";
        };
        "10-eth0" = {
          matchConfig.Name = "eth0";
          networkConfig = {
            Bridge = "br0";
            DHCP = "no";
          };
        };
        "10-wlan0" = {
          matchConfig.Name = "wlan0";
          networkConfig = {
            Bridge = "br0";
            DHCP = "no";
          };
        };
      };
    };
  };
}
