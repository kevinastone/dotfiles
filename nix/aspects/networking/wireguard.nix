{ config, ... }:
{
  flake.aspects.wireguard = {
    includes = [
      (config.flake.aspects.homebrew._.mas { "Wireguard" = 1451685025; })
    ];

    provides = {
      client =
        {
          address,
          publicKey,
          endpoint,
          allowedIPs,
          sopsFile,
          privateKeySecret ? "wg_private_key",
          keepalive ? 25,
          dynamicEndpointRefreshSeconds ? 300,
        }:
        {
          includes = [
            config.flake.aspects.networkd
            config.flake.aspects.sops
          ];

          nixos =
            { config, ... }:
            {
              sops.secrets.${privateKeySecret} = {
                inherit sopsFile;
              };

              networking.firewall.trustedInterfaces = [ "wg0" ];

              networking.wireguard.interfaces.wg0 = {
                inherit dynamicEndpointRefreshSeconds;
                ips = [ address ];
                privateKeyFile = config.sops.secrets.${privateKeySecret}.path;
                peers = [
                  {
                    inherit publicKey endpoint;
                    allowedIPs = if builtins.isList allowedIPs then allowedIPs else [ allowedIPs ];
                    persistentKeepalive = keepalive;
                  }
                ];
              };
            };
        };

      server =
        {
          address,
          peers,
          sopsFile,
          privateKeySecret ? "wg_private_key",
          listenPort ? 51820,
        }:
        {
          includes = [
            config.flake.aspects.networkd
            config.flake.aspects.sops
          ];

          nixos =
            { config, ... }:
            {
              sops.secrets.${privateKeySecret} = {
                inherit sopsFile;
              };

              boot.kernel.sysctl."net.ipv4.ip_forward" = 1;
              networking.firewall = {
                allowedUDPPorts = [ listenPort ];
                trustedInterfaces = [ "wg0" ];
              };

              networking.wireguard.interfaces.wg0 = {
                inherit listenPort peers;
                ips = [ address ];
                privateKeyFile = config.sops.secrets.${privateKeySecret}.path;
              };
            };
        };
    };
  };
}
