{ inputs, lib, ... }:
{
  perSystem =
    { pkgs, system, ... }:
    {
      # Derivations prebuilt by .github/workflows/cache.yaml and pushed to kevinastone.cachix.org
      legacyPackages.cache = pkgs.linkFarm "cachix-targets" (
        lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
          sops-install-secrets = inputs.sops-nix.packages.${system}.sops-install-secrets;
        }
      );
    };
}
