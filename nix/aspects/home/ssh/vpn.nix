{ config, ... }:
let
  inherit (config) vpn;
in
{
  flake.aspects.home.homeManager =
    { lib, ... }:
    let
      clientPeers = lib.filterAttrs (name: _: name != vpn.serverName) vpn.peers;
      jumps = lib.mapAttrs' (host: peer: {
        name = "jump-${host}";
        value = {
          ProxyJump = vpn.host;
          HostName = peer.address;
          ForwardAgent = true;
        };
      }) clientPeers;
    in
    {
      programs.ssh.settings = {
        ${vpn.serverName} = {
          HostName = vpn.host;
          ForwardAgent = true;
        };
        ${vpn.host} = {
          ForwardAgent = true;
        };
      }
      // jumps;
    };
}
