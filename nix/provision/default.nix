{ config, lib, ... }:
let
  inherit (config.flake.lib) writeNuBin;

  hostNames = builtins.attrNames (config.flake.nixosConfigurations or { });
  hosts = lib.concatStringsSep " " hostNames;
  hostsConfig = {
    hosts = hostNames;
    inherit (config.deploy) targetHosts;
  };
in
{
  options.deploy.targetHosts = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
    description = "SSH target hostname overrides (hostName -> SSH host/IP) shared by nix-deploy, nix-provision, and colmena";
  };

  config.perSystem =
    { config, pkgs, ... }:
    let
      withFishCompletion =
        pkg: name: completion:
        pkgs.symlinkJoin {
          inherit name;
          paths = [
            pkg
            (pkgs.writeTextDir "share/fish/vendor_completions.d/${name}.fish" completion)
          ];
        };
      hostsConfigFile = pkgs.writeText "nix-provision-hosts.json" (builtins.toJSON hostsConfig);
    in
    {
      devShell.packages = [
        # keep-sorted start
        config.packages.nix-deploy
        config.packages.nix-installer-iso
        config.packages.nix-provision
        config.packages.sops-init-key
        # keep-sorted end
      ];

      packages.sops-init-key =
        withFishCompletion
          (writeNuBin pkgs {
            script = ./sops-init-key.nu;
            runtimeInputs = [ pkgs.coreutils ];
          })
          "sops-init-key"
          ''
            complete -c sops-init-key -f
            complete -c sops-init-key -s f -l force -d "Overwrite existing key file"
          '';

      packages.nix-provision =
        withFishCompletion
          (writeNuBin pkgs {
            script = ./nix-provision.nu;
            runtimeInputs = [
              pkgs.coreutils
              pkgs.nixos-anywhere
            ];
            env = {
              NIX_HOSTS_CONFIG = "${hostsConfigFile}";
            };
          })
          "nix-provision"
          ''
            complete -c nix-provision -f
            complete -c nix-provision -n "__fish_is_nth_token 1" -a "${hosts}" -d "NixOS host"
            complete -c nix-provision -n "__fish_is_nth_token 2" -a "(__fish_print_hostnames)" -d "SSH target"
            complete -c nix-provision -l phases -xa "kexec disko install reboot" -d "Phases to run"
            complete -c nix-provision -l ssh-port -x -d "SSH port"
            complete -c nix-provision -l post-kexec-ssh-port -x -d "Post-kexec SSH port"
            complete -c nix-provision -l ssh-option -x -d "Extra SSH option"
            complete -c nix-provision -l debug -d "Enable debug output"
            complete -c nix-provision -l show-trace -d "Show detailed evaluation trace"
          '';

      packages.nix-deploy =
        withFishCompletion
          (writeNuBin pkgs {
            script = ./nix-deploy.nu;
            runtimeInputs = [ pkgs.nixos-rebuild ];
            env = {
              NIX_HOSTS_CONFIG = "${hostsConfigFile}";
            };
          })
          "nix-deploy"
          ''
            complete -c nix-deploy -f
            complete -c nix-deploy -n "__fish_is_nth_token 1" -a "${hosts}" -d "NixOS host"
            complete -c nix-deploy -n "__fish_is_nth_token 2" -a "(__fish_print_hostnames)" -d "SSH target"
            complete -c nix-deploy -l build-host -xa "(__fish_print_hostnames)" -d "Remote build host"
            complete -c nix-deploy -l target-host -xa "(__fish_print_hostnames)" -d "Remote target host"
            complete -c nix-deploy -l show-trace -d "Show detailed evaluation trace"
            complete -c nix-deploy -l upgrade -d "Upgrade NixOS channels/inputs"
            complete -c nix-deploy -l fast -d "Skip building nixos-rebuild"
          '';

      packages.nix-installer-iso =
        withFishCompletion
          (writeNuBin pkgs {
            script = ./nix-installer-iso.nu;
            runtimeInputs = [ pkgs.sops ];
          })
          "nix-installer-iso"
          ''
            complete -c nix-installer-iso -f
            complete -c nix-installer-iso -l system -xa "x86_64-linux aarch64-linux" -d "Target system"
            complete -c nix-installer-iso -l builder -xa "(__fish_print_hostnames)" -d "Remote Linux builder"
            complete -c nix-installer-iso -s o -l out-link -r -d "Output symlink path"
            complete -c nix-installer-iso -l no-wifi -d "Omit Wi-Fi credentials"
          '';
    };
}
