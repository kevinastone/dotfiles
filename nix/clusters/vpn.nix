{ config, lib, ... }:
let
  cfg = config.vpn;
  endpoint = "${cfg.host}:${toString cfg.listenPort}";
  server = cfg.peers.${cfg.serverName};

  clientPeers = map (entry: {
    PublicKey = entry.value.publicKey;
    AllowedIPs = [ "${entry.value.address}/32" ];
  }) (lib.attrsToList (lib.filterAttrs (name: _: name != cfg.serverName) cfg.peers));
in
{
  options.vpn = {
    host = lib.mkOption {
      type = lib.types.str;
      default = "wireguard.kevinastone.com";
      description = "Public DNS hostname of the WireGuard hub";
    };

    listenPort = lib.mkOption {
      type = lib.types.port;
      default = 51820;
      description = "UDP listen port of the WireGuard hub";
    };

    subnet = lib.mkOption {
      type = lib.types.str;
      default = "10.200.31.0/24";
      description = "WireGuard IPv4 mesh CIDR";
    };

    serverName = lib.mkOption {
      type = lib.types.str;
      default = "wireguard";
      description = "Host name of the WireGuard hub in vpn.peers";
    };

    peers = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            address = lib.mkOption {
              type = lib.types.str;
              description = "WireGuard IPv4 address without CIDR (e.g. 10.200.31.12)";
            };
            publicKey = lib.mkOption {
              type = lib.types.str;
              description = "WireGuard public key for this peer";
            };
            enableJumpTargetHost = lib.mkOption {
              type = lib.types.bool;
              default = false;
              description = "Use jump-<name> as the default deploy.targetHosts entry for this peer";
            };
          };
        }
      );
      default = { };
      description = "WireGuard peers participating in the VPN mesh";
    };
  };

  config = {
    deploy.targetHosts = lib.concatMapAttrs (
      name: peer:
      lib.optionalAttrs (name != cfg.serverName && peer.enableJumpTargetHost) {
        ${name} = lib.mkDefault "jump-${name}";
      }
    ) cfg.peers;

    flake.aspects.vpn.provides = {
      client =
        { name, sopsFile }:
        let
          peer = cfg.peers.${name};
        in
        {
          includes = [
            (config.flake.aspects.wireguard._.client {
              inherit endpoint sopsFile;
              inherit (server) publicKey;
              address = "${peer.address}/24";
              allowedIPs = cfg.subnet;
            })
          ];
        };

      server =
        { sopsFile }:
        {
          includes = [
            (config.flake.aspects.wireguard._.server {
              inherit sopsFile;
              inherit (cfg) listenPort;
              address = "${server.address}/24";
              peers = clientPeers;
            })
          ];
        };
    };
  };
}
