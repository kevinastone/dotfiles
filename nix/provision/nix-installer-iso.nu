#!/usr/bin/env nu

# Build a headless NixOS minimal installer ISO with SSH keys, mDNS, and Wi-Fi baked in locally
def main [
  --system: string = "x86_64-linux"            # Target system triple
  --builder: string = ""                       # Remote Linux builder SSH host (e.g. ser8)
  --out-link (-o): string = "result"           # Output symlink path
  --no-wifi                                    # Omit Wi-Fi credentials (Ethernet only)
  ...profiles: string                          # Wi-Fi profile names from nix/aspects/networking/wifi/ (default: home)
] {
    let active_profiles = if $no_wifi {
        []
    } else if ($profiles | is-empty) {
        ["home"]
    } else {
        $profiles
    }

    let wpa_conf = if $no_wifi {
        ""
    } else {
        let key_file = (
            $env.SOPS_AGE_KEY_FILE?
            | default ($env.HOME | path join ".config/sops/age/keys.txt")
        )
        if not ($key_file | path exists) {
            print -e $"Missing SOPS age key: ($key_file) \(run 'sops-init-key' to fetch from 1Password\)"
            exit 1
        }

        let blocks = ($active_profiles | each { |profile|
      let sops_file = $"nix/aspects/networking/wifi/($profile).sops.yaml"
      if not ($sops_file | path exists) {
        print -e $"Unknown Wi-Fi profile '($profile)': missing ($sops_file)"
        exit 1
      }
      with-env { SOPS_AGE_KEY_FILE: $key_file } {
        ^sops -d --extract '["wpa_supplicant"]' $sops_file
      }
    })
        $"($blocks | str join "\n")\n"
    }

    let expr = '(builtins.getFlake (toString ./.)).lib.mkInstallerIso { system = "' + $system + '"; wpaConfig = let c = builtins.getEnv "NIX_INSTALLER_WPA_CONF"; in if c == "" then null else c; }'
    if ($builder | is-not-empty) {
        let remote_store = $"ssh-ng://($builder)"
        let out_path = (with-env { NIX_INSTALLER_WPA_CONF: $wpa_conf } {
      ^nix build --impure --eval-store auto --store $remote_store --no-link --print-out-paths --option accept-flake-config true --expr $expr
    } | str trim)
        ^nix copy --from $remote_store --no-check-sigs $out_path
        ^nix build --out-link $out_link $out_path
    } else {
        with-env { NIX_INSTALLER_WPA_CONF: $wpa_conf } {
      ^nix build --impure --out-link $out_link --option accept-flake-config true --expr $expr
    }
    }

    print "Built ISO:"
    ls ($out_link | path join "iso") | where name =~ '\.iso$' | select name size
}
