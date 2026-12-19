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
        }:
        {
          includes = [
            config.flake.aspects.networkd
            config.flake.aspects.sops
          ];

          nixos =
            { config, pkgs, ... }:
            {
              environment.systemPackages = [ pkgs.wireguard-tools ];

              sops.secrets.${privateKeySecret} = {
                inherit sopsFile;
                owner = "systemd-network";
              };

              networking.firewall.trustedInterfaces = [ "wg0" ];

              systemd.network = {
                netdevs."50-wg0" = {
                  netdevConfig = {
                    Name = "wg0";
                    Kind = "wireguard";
                  };
                  wireguardConfig.PrivateKeyFile = config.sops.secrets.${privateKeySecret}.path;
                  wireguardPeers = [
                    {
                      PublicKey = publicKey;
                      AllowedIPs = if builtins.isList allowedIPs then allowedIPs else [ allowedIPs ];
                      Endpoint = endpoint;
                      PersistentKeepalive = keepalive;
                    }
                  ];
                };

                networks."50-wg0" = {
                  matchConfig.Name = "wg0";
                  address = [ address ];
                };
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
            { config, pkgs, ... }:
            {
              environment.systemPackages = [ pkgs.wireguard-tools ];

              sops.secrets.${privateKeySecret} = {
                inherit sopsFile;
                owner = "systemd-network";
              };

              boot.kernel.sysctl."net.ipv4.ip_forward" = 1;
              networking.firewall = {
                allowedUDPPorts = [ listenPort ];
                trustedInterfaces = [ "wg0" ];
              };

              systemd.network = {
                netdevs."50-wg0" = {
                  netdevConfig = {
                    Name = "wg0";
                    Kind = "wireguard";
                  };
                  wireguardConfig = {
                    ListenPort = listenPort;
                    PrivateKeyFile = config.sops.secrets.${privateKeySecret}.path;
                  };
                  wireguardPeers = peers;
                };

                networks."50-wg0" = {
                  matchConfig.Name = "wg0";
                  address = [ address ];
                };
              };
            };
        };
    };
  };
}
