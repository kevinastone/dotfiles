{
  config,
  inputs,
  lib,
  ...
}:
let
  resolveClass = class: aspects: map (a: a.resolve { inherit class; }) aspects;

  defaultPrimaryUser =
    host: users:
    let
      names = builtins.attrNames users;
    in
    if builtins.length names == 1 then
      builtins.head names
    else
      throw "hosts.${host}: set primaryUser explicitly when users does not have exactly 1 entry";

  mkHostOptions = hostName: hostCfg: {
    system = lib.mkOption {
      type = lib.types.str;
      description = "Target platform triple (e.g. x86_64-linux, aarch64-darwin)";
    };

    aspects = lib.mkOption {
      type = lib.types.listOf lib.types.raw;
      default = [ ];
      description = "OS-level flake aspects enabled on this host";
    };

    users = lib.mkOption {
      type = lib.types.attrsOf (lib.types.listOf lib.types.raw);
      default = { };
      description = "Per-user aspect lists (an empty list provisions the OS user without Home Manager)";
    };

    primaryUser = lib.mkOption {
      type = lib.types.str;
      default = defaultPrimaryUser hostName hostCfg.users;
      defaultText = lib.literalExpression "<sole user in users>";
      description = "Primary user for single-user services";
    };

    modules = lib.mkOption {
      type = lib.types.listOf lib.types.deferredModule;
      default = [ ];
      description = "Additional host-specific OS modules";
    };
  };

  mkHomeManager =
    {
      hmModule,
      hostPlatform,
      users,
    }:
    let
      hmUsers = lib.filterAttrs (_: userAspects: userAspects != [ ]) users;
    in
    lib.optionals (hmUsers != { }) [
      hmModule
      ./home-manager.nix
      {
        home-manager = {
          extraSpecialArgs = {
            inherit hostPlatform;
          };
          users = lib.mapAttrs (_user: userAspects: {
            imports = resolveClass "homeManager" userAspects;
          }) hmUsers;
        };
      }
    ];

  mkDarwinSystem =
    hostCfg:
    let
      hostPlatform = lib.systems.elaborate hostCfg.system;
      allOsAspects = hostCfg.aspects ++ lib.flatten (lib.attrValues hostCfg.users);
    in
    inputs.nix-darwin.lib.darwinSystem {
      specialArgs = {
        inherit (inputs) nixpkgs;
        inherit (config.flake.lib) sshKeyFiles;
      };
      modules =
        resolveClass "darwin" allOsAspects
        ++ hostCfg.modules
        ++ mkHomeManager {
          hmModule = inputs.home-manager.darwinModules.home-manager;
          inherit hostPlatform;
          inherit (hostCfg) users;
        }
        ++ [
          {
            nixpkgs.hostPlatform = hostCfg.system;
            system.primaryUser = hostCfg.primaryUser;
          }
          ./default.nix
          ./darwin
        ];
    };

  defaultNixosAspects = [
    # keep-sorted start
    config.flake.aspects.networkd
    config.flake.aspects.password
    # keep-sorted end
  ];

  mkNixosSystem =
    hostCfg:
    let
      hostPlatform = lib.systems.elaborate hostCfg.system;
      allOsAspects = defaultNixosAspects ++ hostCfg.aspects ++ lib.flatten (lib.attrValues hostCfg.users);
    in
    inputs.nixpkgs.lib.nixosSystem {
      specialArgs = {
        inherit (inputs) nixpkgs;
        inherit (config.flake.lib) sshKeyFiles;
      };
      modules =
        resolveClass "nixos" allOsAspects
        ++ hostCfg.modules
        ++ mkHomeManager {
          hmModule = inputs.home-manager.nixosModules.home-manager;
          inherit hostPlatform;
          inherit (hostCfg) users;
        }
        ++ [
          {
            nixpkgs.hostPlatform = hostCfg.system;
            networking.hostName = hostCfg.hostName;
            system.primaryUser = hostCfg.primaryUser;
            users.users = lib.mapAttrs (_user: _userAspects: {
              isNormalUser = true;
              extraGroups = [ "wheel" ];
            }) hostCfg.users;
          }
          ./default.nix
          ./nixos
        ];
    };
in
{
  options.hosts = {
    mixins = lib.mkOption {
      type = lib.types.attrsOf lib.types.deferredModule;
      default = { };
      description = "Reusable host-level submodule mixins imported via hosts.{nixos,darwin}.<name>.imports";
    };

    darwin = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submoduleWith {
          modules = [
            (
              { name, config, ... }:
              {
                options = mkHostOptions name config;
              }
            )
          ];
        }
      );
      default = { };
      description = "Declarative nix-darwin host definitions compiled into flake.darwinConfigurations";
    };

    nixos = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submoduleWith {
          modules = [
            (
              { name, config, ... }:
              {
                options = mkHostOptions name config // {
                  hostName = lib.mkOption {
                    type = lib.types.str;
                    default = name;
                    defaultText = lib.literalExpression "<name>";
                    description = "System networking.hostName";
                  };

                  targetHost = lib.mkOption {
                    type = lib.types.nullOr lib.types.str;
                    default = null;
                    description = "Default SSH target host/alias for nix-deploy, nix-provision, and colmena";
                  };
                };
              }
            )
          ];
        }
      );
      default = { };
      description = "Declarative NixOS host definitions compiled into flake.nixosConfigurations";
    };
  };

  config = {
    deploy.targetHosts = lib.concatMapAttrs (
      name: hostCfg:
      lib.optionalAttrs (hostCfg.targetHost != null) {
        ${name} = hostCfg.targetHost;
      }
    ) config.hosts.nixos;

    flake = {
      darwinConfigurations = lib.mapAttrs (_name: mkDarwinSystem) config.hosts.darwin;
      nixosConfigurations = lib.mapAttrs (_name: mkNixosSystem) config.hosts.nixos;
    };
  };
}
