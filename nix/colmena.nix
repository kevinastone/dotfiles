{
  config,
  inputs,
  lib,
  ...
}:
let
  deployableHosts = config.colmena.hosts;
  nixosConfigs = config.flake.nixosConfigurations;

  mkNode = name: meta: {
    imports = nixosConfigs.${name}._module.args.modules;
    deployment = lib.filterAttrs (_: v: v != null) {
      inherit (meta)
        tags
        targetUser
        buildOnTarget
        ;
      targetHost =
        if meta.targetHost != null then meta.targetHost else config.deploy.targetHosts.${name} or null;
    };
  };
in
{
  options.colmena.hosts = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          tags = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Colmena deployment tags (e.g. k8s, vpn, arcade)";
          };
          targetHost = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "SSH host/IP (defaults to node name)";
          };
          targetUser = lib.mkOption {
            type = lib.types.nullOr lib.types.str;
            default = null;
            description = "SSH user (defaults to colmena default targetUser)";
          };
          buildOnTarget = lib.mkOption {
            type = lib.types.nullOr lib.types.bool;
            default = null;
            description = "Build derivation on the target host";
          };
        };
      }
    );
    default = { };
    description = "Hosts managed by Colmena, referencing flake.nixosConfigurations.<name>";
  };

  config = {
    flake-file.inputs.colmena = {
      url = "github:zhaofengli/colmena";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        stable.follows = "nixpkgs";
        systems.follows = "systems";
      };
    };

    flake.colmenaHive = inputs.colmena.lib.makeHive (
      {
        meta = {
          nixpkgs = import inputs.nixpkgs { system = "x86_64-linux"; };
          nodeSpecialArgs = lib.mapAttrs (name: _: nixosConfigs.${name}._module.specialArgs) deployableHosts;
          nodeNixpkgs = lib.mapAttrs (name: _: nixosConfigs.${name}.pkgs) deployableHosts;
          allowApplyAll = false;
        };

        defaults = {
          deployment = {
            targetUser = "kstone";
            buildOnTarget = true;
          };
        };
      }
      // lib.mapAttrs mkNode deployableHosts
    );
  };
}
