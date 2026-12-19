{ config, ... }:
{
  flake.aspects.networkd.provides.static =
    {
      match,
      address,
      gateway ? null,
      priority ? 20,
    }:
    {
      includes = [ config.flake.aspects.networkd ];
      nixos =
        { lib, ... }:
        {
          systemd.network.networks."${toString priority}-static" = {
            matchConfig.Name = match;
            address = [ address ];
            networkConfig.DHCP = "no";
            routes = lib.optional (gateway != null) { Gateway = gateway; };
          };
        };
    };
}
