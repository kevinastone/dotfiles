{ config, ... }:
let
  mkOtgNetwork = address: {
    includes = [ config.flake.aspects.networkd ];

    nixos.systemd.network.networks."10-usb-dhcp" = {
      matchConfig.Name = "usb*";
      networkConfig = {
        DHCPServer = true;
        DHCP = "no";
        MulticastDNS = true;
      };
      address = [ address ];
      dhcpServerConfig = {
        PoolOffset = 32;
        PoolSize = 128;
        EmitRouter = false;
        EmitNTP = false;
        EmitDNS = false;
        EmitTimezone = false;
      };
    };
  };
in
{
  flake.aspects.otg-dhcp = mkOtgNetwork "10.100.0.1/24" // {
    provides.network = mkOtgNetwork;
  };
}
