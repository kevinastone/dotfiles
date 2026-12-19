{ config, ... }:
{
  flake.aspects.networkd.provides.vlan =
    {
      device,
      id,
      address,
      gateway,
    }:
    let
      vlanName = "${device}.${toString id}";
    in
    {
      includes = [ config.flake.aspects.networkd ];
      nixos.systemd.network = {
        netdevs."10-${vlanName}" = {
          netdevConfig = {
            Name = vlanName;
            Kind = "vlan";
          };
          vlanConfig.Id = id;
        };

        networks."10-${device}" = {
          matchConfig.Name = device;
          networkConfig = {
            DHCP = "yes";
            MulticastDNS = true;
          };
          vlan = [ vlanName ];
        };

        networks."10-${vlanName}" = {
          matchConfig.Name = vlanName;
          networkConfig = {
            DHCP = "no";
            MulticastDNS = false;
          };
          address = [ address ];
          routes = [ { Gateway = gateway; } ];
        };
      };
    };
}
