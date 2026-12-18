{ config, inputs }:
let
  inherit (inputs.nixpkgs) lib;
in
{
  mkDarwinSystem =
    {
      system,
      username,
      aspects ? [ ],
      modules ? [ ],
    }:
    let
      hostPlatform = lib.systems.elaborate system;
      allAspects = [ config.flake.aspects.home ] ++ aspects;
    in
    inputs.nix-darwin.lib.darwinSystem {
      specialArgs = {
        inherit (inputs) nixpkgs;
      };
      modules =
        map (a: a.resolve { class = "darwin"; }) allAspects
        ++ modules
        ++ [
          {
            nixpkgs.hostPlatform = system;
            system.primaryUser = username;
            home-manager = {
              extraSpecialArgs = {
                inherit hostPlatform;
              };
              users.${username}.imports = map (a: a.resolve { class = "homeManager"; }) allAspects;
            };
          }
          ../default.nix
          ../darwin
        ];
    };
}
