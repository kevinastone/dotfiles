{
  config,
  flake-parts-lib,
  inputs,
  lib,
  ...
}:
let
  topConfig = config;

  runners = [
    {
      system = "x86_64-linux";
      os = "ubuntu-latest";
    }
    {
      system = "aarch64-linux";
      os = "ubuntu-24.04-arm";
    }
  ];
in
{
  options.perSystem = flake-parts-lib.mkPerSystemOption {
    options.cachePackages = lib.mkOption {
      type = lib.types.attrsOf lib.types.package;
      default = { };
      description = "Packages prebuilt by .github/workflows/cache.yaml and pushed to kevinastone.cachix.org";
    };
  };

  config.perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    let
      sopsPackages = inputs.sops-nix.packages.${system} or { };
    in
    {
      cachePackages = lib.optionalAttrs (sopsPackages ? sops-install-secrets) {
        inherit (sopsPackages) sops-install-secrets;
      };

      legacyPackages = {
        cache = lib.filterAttrs (_: lib.meta.availableOn pkgs.stdenv.hostPlatform) config.cachePackages;

        cacheMatrix.include = lib.concatMap (
          r:
          map (pkg: r // { inherit pkg; }) (
            builtins.attrNames (topConfig.flake.legacyPackages.${r.system}.cache or { })
          )
        ) runners;
      };
    };
}
