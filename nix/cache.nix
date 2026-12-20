{ inputs, lib, ... }:
{
  perSystem =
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
      # Derivations prebuilt by .github/workflows/cache.yaml and pushed to kevinastone.cachix.org
      legacyPackages.cache = pkgs.linkFarm "cachix-targets" (
        lib.filterAttrs (_: lib.meta.availableOn pkgs.stdenv.hostPlatform) (
          config.packages
          // lib.optionalAttrs (sopsPackages ? sops-install-secrets) {
            inherit (sopsPackages) sops-install-secrets;
          }
        )
      );
    };
}
