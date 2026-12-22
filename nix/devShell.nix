{ flake-parts-lib, lib, ... }:
{
  options.perSystem = flake-parts-lib.mkPerSystemOption {
    options.devShell.packages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "Packages added to devShells.default";
    };
  };

  config.perSystem =
    { config, pkgs, ... }:
    {
      devShell.packages = with pkgs; [
        # keep-sorted start
        age
        colmena
        google-cloud-sdk
        nixos-anywhere
        nixos-rebuild
        opentofu
        qemu
        sops
        # keep-sorted end
      ];

      devShells.default = pkgs.mkShellNoCC {
        packages = config.devShell.packages;
      };
    };
}
