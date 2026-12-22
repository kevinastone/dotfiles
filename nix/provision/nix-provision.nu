#!/usr/bin/env nu

# Provision a NixOS host via nixos-anywhere with the SOPS age key injected
def main [
  host: string     # NixOS host name
  ...rest: string  # Optional SSH target, followed by `--` and extra nixos-anywhere args
] {
    let cfg = if ($env.NIX_HOSTS_CONFIG? | is-not-empty) {
        open $env.NIX_HOSTS_CONFIG
    } else {
        {
            hosts: []
            targetHosts: {}
        }
    }
    let valid_hosts = $cfg.hosts
    if ($valid_hosts | is-not-empty) and ($host not-in $valid_hosts) {
        print -e $"Unknown NixOS host: '($host)' \(expected one of: ($valid_hosts | str join ' ')\)"
        exit 1
    }

    let target_hosts = $cfg.targetHosts
    let parsed = if ($rest | is-not-empty) and (not ($rest.0 | str starts-with "-")) {
        {
            target: $rest.0
            args: ($rest | skip 1)
        }
    } else {
        let default_target = if $host in $target_hosts {
            $target_hosts | get $host
        } else {
            $host
        }
        {target: $default_target, args: $rest}
    }

    let key_file = (
        $env.SOPS_AGE_KEY_FILE?
        | default ($env.HOME | path join ".config/sops/age/keys.txt")
    )
    if not ($key_file | path exists) {
        print -e $"Missing SOPS age key: ($key_file) \(run 'sops-init-key' to fetch from 1Password\)"
        exit 1
    }

    let extra = (^mktemp -d | str trim)
    try {
        let sops_dir = $extra | path join "var/lib/sops-nix"
        mkdir $sops_dir
        ^install -m 600 $key_file ($sops_dir | path join "key.txt")

        ^nixos-anywhere --flake $".#($host)" --build-on remote --extra-files $extra --option accept-flake-config true --ssh-option StrictHostKeyChecking=no --ssh-option UserKnownHostsFile=/dev/null ...$parsed.args $parsed.target
    } catch {|err|
        rm -rf $extra
        error make $err
    }
    rm -rf $extra
}
