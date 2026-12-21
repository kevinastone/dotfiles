{ config, lib, ... }:
let
  hostNames = builtins.attrNames (config.flake.nixosConfigurations or { });
  hosts = lib.concatStringsSep " " hostNames;

  validateHost = lib.optionalString (hostNames != [ ]) ''
    case "$host" in
      ${lib.concatMapStringsSep " | " lib.escapeShellArg hostNames}) ;;
      *)
        echo "Unknown NixOS host: '$host' (expected one of: ${hosts})" >&2
        exit 1
        ;;
    esac
  '';

  resolveTarget = ''
    case "$host" in
    ${lib.concatStringsSep "\n" (
      lib.mapAttrsToList (
        name: target: "  ${lib.escapeShellArg name}) target=${lib.escapeShellArg target} ;;"
      ) config.deploy.targetHosts
    )}
      *) target="$host" ;;
    esac
  '';
in
{
  options.deploy.targetHosts = lib.mkOption {
    type = lib.types.attrsOf lib.types.str;
    default = { };
    description = "SSH target hostname overrides (hostName -> SSH host/IP) shared by nix-deploy, nix-provision, and colmena";
  };

  config.perSystem =
    { pkgs, ... }:
    let
      withFishCompletion =
        pkg: completion:
        pkgs.symlinkJoin {
          inherit (pkg) name;
          paths = [
            pkg
            (pkgs.writeTextDir "share/fish/vendor_completions.d/${pkg.name}.fish" completion)
          ];
        };
    in
    {
      packages.sops-init-key =
        withFishCompletion
          (pkgs.writeShellApplication {
            name = "sops-init-key";
            runtimeInputs = [ pkgs.coreutils ];
            text = ''
              force=0
              if [ "''${1:-}" = "--force" ] || [ "''${1:-}" = "-f" ]; then
                force=1
                shift
              fi

              if [ "$#" -gt 0 ]; then
                echo "Usage: sops-init-key [--force]" >&2
                exit 1
              fi

              key_file="''${SOPS_AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}"
              if [ -f "$key_file" ] && [ "$force" -ne 1 ]; then
                echo "SOPS age key already exists at $key_file (use --force to overwrite)." >&2
                exit 0
              fi

              if ! command -v op >/dev/null 2>&1; then
                echo "1Password CLI ('op') not found on PATH." >&2
                exit 1
              fi

              key="$(op read 'op://Personal/sops-age-key/notesPlain')"

              key_dir="$(dirname "$key_file")"
              mkdir -p "$key_dir"
              chmod 700 "$key_dir"
              umask 077
              printf '%s\n' "$key" >"$key_file"
              echo "Wrote SOPS age key to $key_file"
            '';
          })
          ''
            complete -c sops-init-key -f
            complete -c sops-init-key -s f -l force -d "Overwrite existing key file"
          '';

      packages.nix-provision =
        withFishCompletion
          (pkgs.writeShellApplication {
            name = "nix-provision";
            runtimeInputs = [ pkgs.nixos-anywhere ];
            text = ''
              if [ "$#" -lt 1 ]; then
                echo "Usage: nix-provision <host> [target] [nixos-anywhere args...]" >&2
                exit 1
              fi

              host="$1"
              shift
              ${validateHost}

              if [ "$#" -gt 0 ] && [[ "$1" != -* ]]; then
                target="$1"
                shift
              else
                ${resolveTarget}
              fi

              key_file="''${SOPS_AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}"
              if [ ! -f "$key_file" ]; then
                echo "Missing SOPS age key: $key_file (run 'sops-init-key' to fetch from 1Password)" >&2
                exit 1
              fi

              extra="$(mktemp -d)"
              trap 'rm -rf "$extra"' EXIT
              mkdir -p "$extra/var/lib/sops-nix"
              install -m 600 "$key_file" "$extra/var/lib/sops-nix/key.txt"

              exec nixos-anywhere \
                --flake ".#$host" \
                --build-on remote \
                --extra-files "$extra" \
                --option accept-flake-config true \
                --ssh-option StrictHostKeyChecking=no \
                --ssh-option UserKnownHostsFile=/dev/null \
                "$@" \
                "$target"
            '';
          })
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
          (pkgs.writeShellApplication {
            name = "nix-deploy";
            runtimeInputs = [ pkgs.nixos-rebuild ];
            text = ''
              if [ "$#" -lt 1 ]; then
                echo "Usage: nix-deploy <host> [target] [nixos-rebuild args...]" >&2
                exit 1
              fi

              host="$1"
              shift
              ${validateHost}

              if [ "$#" -gt 0 ] && [[ "$1" != -* ]]; then
                target="$1"
                shift
              else
                ${resolveTarget}
              fi

              # Prevent nixos-rebuild's default ControlMaster/ControlPath from colliding
              # with Lima's persistent ControlMaster socket (which corrupts nix-copy-closure).
              export NIXOS_REBUILD_SSH_DEFAULT_OPTS="''${NIXOS_REBUILD_SSH_DEFAULT_OPTS-}"

              exec nixos-rebuild switch \
                --flake ".#$host" \
                --target-host "$target" \
                --build-host "$target" \
                --sudo \
                "$@"
            '';
          })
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
    };
}
