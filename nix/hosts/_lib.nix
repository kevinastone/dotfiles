{ inputs }:
let
  inherit (inputs.nixpkgs) lib;

  resolveClass = class: aspects: map (a: a.resolve { inherit class; }) aspects;

  defaultPrimaryUser =
    fn: users:
    let
      names = builtins.attrNames users;
    in
    if builtins.length names == 1 then
      builtins.head names
    else
      throw "${fn}: set primaryUser when users does not have exactly 1 entry";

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
      ../home-manager.nix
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
in
{
  mkDarwinSystem =
    {
      system,
      aspects ? [ ],
      users ? { },
      primaryUser ? defaultPrimaryUser "mkDarwinSystem" users,
      modules ? [ ],
    }:
    let
      hostPlatform = lib.systems.elaborate system;
      allOsAspects = aspects ++ lib.flatten (lib.attrValues users);
    in
    inputs.nix-darwin.lib.darwinSystem {
      specialArgs = {
        inherit (inputs) nixpkgs;
      };
      modules =
        resolveClass "darwin" allOsAspects
        ++ modules
        ++ mkHomeManager {
          hmModule = inputs.home-manager.darwinModules.home-manager;
          inherit hostPlatform users;
        }
        ++ [
          {
            nixpkgs.hostPlatform = system;
            system.primaryUser = primaryUser;
          }
          ../default.nix
          ../darwin
        ];
    };

  mkNixosSystem =
    {
      system,
      hostName,
      aspects ? [ ],
      users ? { },
      primaryUser ? defaultPrimaryUser "mkNixosSystem" users,
      modules ? [ ],
    }:
    let
      hostPlatform = lib.systems.elaborate system;
      allOsAspects = aspects ++ lib.flatten (lib.attrValues users);
    in
    inputs.nixpkgs.lib.nixosSystem {
      specialArgs = {
        inherit (inputs) nixpkgs;
      };
      modules =
        resolveClass "nixos" allOsAspects
        ++ modules
        ++ mkHomeManager {
          hmModule = inputs.home-manager.nixosModules.home-manager;
          inherit hostPlatform users;
        }
        ++ [
          {
            nixpkgs.hostPlatform = system;
            networking.hostName = hostName;
            system.primaryUser = primaryUser;
            users.users = lib.mapAttrs (_user: _userAspects: {
              isNormalUser = true;
              extraGroups = [ "wheel" ];
            }) users;
          }
          ../default.nix
          ../nixos
        ];
    };

  # Wrap a host module to run as a nixos-lima VM (adds hardware._.lima and deploy.targetHosts).
  withLima =
    { config, hostName }:
    hostModule:
    hostModule
    // {
      deploy.targetHosts.${hostName} = "lima-${hostName}";
      flake.nixosConfigurations.${hostName} =
        hostModule.flake.nixosConfigurations.${hostName}.extendModules
          {
            modules = resolveClass "nixos" [ config.flake.aspects.hardware._.lima ];
          };
    };
}
