{ lib }:
{
  # Pin a nixpkgs package by version + src hash, exporting flake.overlays.<name>,
  # perSystem.packages.<name>, and perSystem.cachePackages.<name> (when supported by hostPlatform).
  mkPinnedPackage =
    {
      name,
      attr ? name,
      version,
      hash,
    }:
    let
      overlay = _final: prev: {
        ${attr} = prev.${attr}.overrideAttrs (old: {
          inherit version;
          src = old.src.override {
            tag = "v${version}";
            inherit hash;
          };
        });
      };
    in
    {
      flake.overlays.${name} = overlay;

      perSystem =
        { pkgs, ... }:
        let
          pkg = (pkgs.extend overlay).${name};
          exported = lib.optionalAttrs (lib.meta.availableOn pkgs.stdenv.hostPlatform pkg) {
            ${name} = pkg;
          };
        in
        {
          packages = exported;
          cachePackages = exported;
        };
    };
}
