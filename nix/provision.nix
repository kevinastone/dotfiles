{
  perSystem =
    { pkgs, ... }:
    {
      packages.nix-provision = pkgs.writeShellApplication {
        name = "nix-provision";
        runtimeInputs = [ pkgs.nixos-anywhere ];
        text = ''
          if [ "$#" -lt 2 ]; then
            echo "Usage: nix-provision <host> <target> [nixos-anywhere args...]" >&2
            exit 1
          fi

          host="$1"
          target="$2"
          shift 2

          key_file="''${SOPS_AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}"
          if [ ! -f "$key_file" ]; then
            echo "Missing SOPS age key: $key_file" >&2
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
      };
    };
}
