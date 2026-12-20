{
  perSystem =
    { config, pkgs, ... }:
    {
      devShells.default = pkgs.mkShellNoCC {
        packages =
          (with pkgs; [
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
          ])
          ++ [
            config.packages.nix-deploy
            config.packages.nix-provision
            config.packages.sops-init-key
          ];
      };
    };
}
