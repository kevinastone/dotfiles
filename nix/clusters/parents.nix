{ config, lib, ... }:
let
  cfg = config.parents;
in
{
  options.parents = {
    hosts = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Host names belonging to the parents site";
    };
  };

  config = {
    colmena.hosts = lib.genAttrs cfg.hosts (_: {
      tags = [ "parents" ];
    });

    vpn.peers = lib.genAttrs cfg.hosts (_: {
      enableJumpTargetHost = true;
    });

    hosts.nixos = lib.genAttrs cfg.hosts (_: {
      aspects = [ config.flake.aspects.parents ];
    });

    flake.aspects.parents.nixos = {
      time.timeZone = "America/Chicago";
    };
  };
}
