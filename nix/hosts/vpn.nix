{ config, lib, ... }:
let
  vpn = {
    endpoint = "wireguard.kevinastone.com:51820";
    subnet = "10.200.31.0/24";
    listenPort = 51820;
    serverName = "wireguard";
  };

  server = config.vpn.peers.${vpn.serverName};

  clientPeers = map (entry: {
    PublicKey = entry.value.publicKey;
    AllowedIPs = [ "${entry.value.address}/32" ];
  }) (lib.attrsToList (lib.filterAttrs (name: _: name != vpn.serverName) config.vpn.peers));
in
{
  options.vpn.peers = lib.mkOption {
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
        };
      }
    );
    default = { };
    description = "WireGuard peers participating in the VPN mesh";
  };

  config = {
    # External (not yet migrated to NixOS) VPN peers; move into each host file when defined
    vpn.peers = {
      wireguard = {
        address = "10.200.31.2";
        publicKey = "r995tVs36NJ9BDVobhoX+oynYCrdY+mieVR7xJt6hS4=";
      };
      sprite = {
        address = "10.200.31.10";
        publicKey = "LXLm67LB2mplnC11JuhqOcBjkix9KD9OdiKFIDjoqVo=";
      };
    };

    flake.aspects.vpn.provides = {
      client =
        { name, sopsFile }:
        let
          peer = config.vpn.peers.${name};
        in
        {
          includes = [
            (config.flake.aspects.wireguard._.client {
              inherit sopsFile;
              inherit (server) publicKey;
              inherit (vpn) endpoint;
              address = "${peer.address}/24";
              allowedIPs = vpn.subnet;
            })
          ];
        };

      server =
        { sopsFile }:
        {
          includes = [
            (config.flake.aspects.wireguard._.server {
              inherit sopsFile;
              inherit (vpn) listenPort;
              address = "${server.address}/24";
              peers = clientPeers;
            })
          ];
        };
    };
  };
}
