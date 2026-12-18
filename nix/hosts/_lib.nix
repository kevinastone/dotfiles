{ config, inputs }:
let
  inherit (inputs.nixpkgs) lib;
in
{
  mkDarwinSystem =
    {
      system,
      username ? "kstone",
      aspects ? [ ],
      modules ? [ ],
    }:
    let
      hostPlatform = lib.systems.elaborate system;
      allAspects = [ config.flake.aspects.home ] ++ aspects;
    in
    inputs.nix-darwin.lib.darwinSystem {
      specialArgs = {
        inherit inputs hostPlatform;
        inherit (inputs) self nixpkgs;
      };
      modules =
        map (a: a.resolve { class = "darwin"; }) allAspects
        ++ modules
        ++ [
          {
            nixpkgs.hostPlatform = system;
            system.primaryUser = username;
          }
          ../default.nix
          ../darwin
          inputs.home-manager.darwinModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              extraSpecialArgs = {
                inherit inputs hostPlatform;
              };
              users.${username}.imports = map (a: a.resolve { class = "homeManager"; }) allAspects;
            };
          }
        ];
    };
}
