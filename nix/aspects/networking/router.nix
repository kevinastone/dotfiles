{ config, ... }:
let
  mkRouter = address: {
    includes = [ config.flake.aspects.networkd ];

    nixos.systemd.network = {
      netdevs."08-bridge-br0".netdevConfig = {
        Name = "br0";
        Kind = "bridge";
      };

      networks = {
        "08-br0" = {
          matchConfig.Name = "br0";
          address = [ address ];
          networkConfig = {
            DHCPServer = true;
            IPMasquerade = "ipv4";
            IPv4Forwarding = true;
            ConfigureWithoutCarrier = true;
            MulticastDNS = true;
          };
        };
        "08-eth0" = {
          matchConfig.Name = "eth0";
          networkConfig.DHCP = "yes";
        };
      };
    };
  };
in
{
  flake.aspects.router = mkRouter "10.10.0.1/24" // {
    provides.network = mkRouter;
  };
}
