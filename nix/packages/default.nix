{ lib, ... }:
let
  # Custom packages built via pkgs.callPackage
  customPackages = {
    # keep-sorted start
    all-killer-no-filler = ./all-killer-no-filler.nix;
    linuxcnc = ./linuxcnc;
    mesaflash = ./mesaflash.nix;
    tiny-best-set = ./tiny-best-set.nix;
    # keep-sorted end
  };

  # Nixpkgs packages pinned to a specific version + upstream source hash
  pinnedPackages = {
    # keep-sorted start block=yes
    cri-o = {
      attr = "cri-o-unwrapped";
      version = "1.37.5";
      hash = "sha256-D+n4118YAp+8y0Sxtl35dXivKd4zO1UWmxuYDVeAwtk=";
    };
    kubernetes = {
      version = "1.38.0";
      hash = "sha256-6ozOr5Ml3HMrfA3YD0Qhfaxw9RvDxdB0eE2Aad3eoUo=";
    };
    # keep-sorted end
  };

  overlays =
    lib.mapAttrs (name: path: final: _prev: {
      ${name} = final.callPackage path { };
    }) customPackages
    // lib.mapAttrs (
      name:
      {
        attr ? name,
        version,
        hash,
      }:
      _final: prev: {
        ${attr} = prev.${attr}.overrideAttrs (old: {
          inherit version;
          src = old.src.override {
            tag = "v${version}";
            inherit hash;
          };
        });
      }
    ) pinnedPackages;
in
{
  flake.overlays = overlays;

  perSystem =
    { pkgs, ... }:
    let
      exported = lib.concatMapAttrs (
        name: overlay:
        let
          pkg = (pkgs.extend overlay).${name};
        in
        lib.optionalAttrs (lib.meta.availableOn pkgs.stdenv.hostPlatform pkg) {
          ${name} = pkg;
        }
      ) overlays;
    in
    {
      packages = exported;
      cachePackages = exported;
    };
}
