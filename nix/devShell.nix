{
  perSystem =
    { config, pkgs, ... }:
    {
      devShells.default = pkgs.mkShellNoCC {
        packages =
          (with pkgs; [
            # keep-sorted start
            age
            nixos-anywhere
            nixos-rebuild
            qemu
            sops
            # keep-sorted end
          ])
          ++ [
            config.packages.nix-provision
          ];
      };
    };
}
