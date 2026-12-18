{ inputs }:
let
  inherit (inputs.nixpkgs) lib;

  resolveClass = class: aspects: map (a: a.resolve { inherit class; }) aspects;

  mkHomeManager =
    { hostPlatform, users }:
    lib.optionalAttrs (users != { }) {
      home-manager = {
        extraSpecialArgs = {
          inherit hostPlatform;
        };
        users = lib.mapAttrs (_user: userAspects: {
          imports = resolveClass "homeManager" userAspects;
        }) users;
      };
    };
in
{
  mkDarwinSystem =
    {
      system,
      aspects ? [ ],
      users ? { },
      primaryUser ? (
        let
          names = builtins.attrNames users;
        in
        if builtins.length names == 1 then
          builtins.head names
        else
          throw "mkDarwinSystem: set primaryUser when users does not have exactly 1 entry"
      ),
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
        ++ [
          (
            {
              nixpkgs.hostPlatform = system;
              system.primaryUser = primaryUser;
            }
            // mkHomeManager { inherit hostPlatform users; }
          )
          ../default.nix
          ../darwin
        ];
    };
}
