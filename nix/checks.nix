{ config, lib, ... }:
{
  perSystem =
    { system, ... }:
    let
      filterBySystem = lib.filterAttrs (_: cfg: cfg.config.nixpkgs.hostPlatform.system == system);

      nixosChecks = lib.mapAttrs' (
        name: cfg: lib.nameValuePair "nixos-${name}" cfg.config.system.build.toplevel
      ) (filterBySystem (config.flake.nixosConfigurations or { }));

      darwinChecks = lib.mapAttrs' (name: cfg: lib.nameValuePair "darwin-${name}" cfg.system) (
        filterBySystem (config.flake.darwinConfigurations or { })
      );
    in
    {
      checks = nixosChecks // darwinChecks;
    };
}
