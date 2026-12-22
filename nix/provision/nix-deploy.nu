#!/usr/bin/env nu

# Deploy a NixOS configuration via nixos-rebuild switch
def main [
  host: string     # NixOS host name
  ...rest: string  # Optional SSH target, followed by `--` and extra nixos-rebuild args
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

    # Prevent nixos-rebuild's default ControlMaster/ControlPath from colliding
    # with Lima's persistent ControlMaster socket (which corrupts nix-copy-closure).
    let ssh_opts = $env.NIXOS_REBUILD_SSH_DEFAULT_OPTS? | default ""
    with-env { NIXOS_REBUILD_SSH_DEFAULT_OPTS: $ssh_opts } {
    ^nixos-rebuild switch --flake $".#($host)" --target-host $parsed.target --build-host $parsed.target --sudo ...$parsed.args
  }
}
