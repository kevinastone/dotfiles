{
  config,
  inputs,
  ...
}:
let
  mkInstallerIso =
    {
      system ? "x86_64-linux",
      wpaConfig ? null,
    }:
    (inputs.nixpkgs.lib.nixosSystem {
      inherit system;
      modules = [
        "${inputs.nixpkgs}/nixos/modules/installer/cd-dvd/installation-cd-minimal.nix"
        (config.flake.aspects.networkd._.wireless.resolve { class = "nixos"; })
        (
          { lib, pkgs, ... }:
          {
            # Skip man pages / NixOS manual to keep the headless ISO small and fast to build
            documentation.enable = lib.mkForce false;

            networking = {
              hostName = "nixos-installer";

              # installation-cd-minimal enables NetworkManager by default; disable it
              # so systemd-networkd + wpa_supplicant don't conflict with it.
              networkmanager.enable = lib.mkForce false;

              wireless = lib.mkIf (wpaConfig != null) {
                enable = true;
                extraConfig = ''
                  country=US
                ''
                + "\n"
                + wpaConfig;
              };
            };

            # Authorized SSH keys for root so nix-provision can connect immediately
            services.openssh = {
              enable = true;
              settings = {
                PermitRootLogin = "prohibit-password";
                PasswordAuthentication = false;
              };
            };
            users.users.root.openssh.authorizedKeys.keyFiles = config.flake.lib.sshKeyFiles;

            environment.systemPackages = with pkgs; [
              gptfdisk
              parted
            ];
          }
        )
      ];
    }).config.system.build.isoImage;
in
{
  flake.lib.mkInstallerIso = mkInstallerIso;
}
