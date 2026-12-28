# Dotfiles & Homelab Nix Configuration

Declarative macOS (`nix-darwin`) and NixOS fleet configuration built with `flake-parts`, `flake-aspects`, `flake-file`, and `sops-nix`.

## Layout

- `nix/aspects/` — reusable OS and Home Manager capabilities (single-host aspects)
- `nix/clusters/` — cross-host topologies and registries (`k8s`, `otlp`, `vpn`)
- `nix/hosts/` — per-machine definitions (`m1max`, `ser5`, `ser5max`, `ser8`, `sprite`, `wireguard`, `vm-test`, `linuxcnc-test`)
- `nix/keys/` — shared public SSH keys
- `nix/packages/` — custom and version-pinned packages/overlays (`kubernetes`, `cri-o`)

## macOS (`nix-darwin`)

### Install Nix

```sh
curl -fsSL https://install.determinate.systems/nix | sh -s -- install --prefer-upstream-nix
```

### Bootstrap & Rebuild

```sh
# Initial bootstrap
sudo nix run nix-darwin -- switch --flake ~/dotfiles --accept-flake-config

# Subsequent rebuilds
sudo darwin-rebuild switch --flake ~/dotfiles
```

### Alfred

1. After installing the Powerpack license, open **Preferences → Advanced → Syncing** and set the sync folder.
1. The `alfred` directory has snapshots of key files.

## NixOS Hosts

Enter the devShell (`direnv allow` or `nix develop`) to get `colmena`, `nix-installer-iso`, `nix-provision`, `nix-deploy`, `nixos-anywhere`, `nixos-rebuild`, `sops`, `age`, `tofu`, `gcloud`, and `qemu`.

### Building a Bootable Installer ISO (`nix-installer-iso`)

Builds a headless minimal NixOS installer ISO (`result/iso/*.iso`) with root SSH keys, mDNS, and Wi-Fi credentials baked in locally from `nix/aspects/networking/wifi/<profile>.sops.yaml` (defaults to `home`; requires `~/.config/sops/age/keys.txt` unless `--no-wifi` is passed):

```sh
nix-installer-iso [--system <triple>] [--builder <host>] [-o <out-link>] [--no-wifi] [profiles...]

# Examples:
# Build on a remote Linux host (needed from macOS) with default `home` Wi-Fi
nix-installer-iso --builder ser8

# Build for aarch64 without Wi-Fi credentials (Ethernet only)
nix-installer-iso --builder ser8 --system aarch64-linux --no-wifi

# Run without entering the devShell
nix run .#nix-installer-iso -- --builder ser8
```

### Provisioning a New Host (`nix-provision`)

Requires your SOPS age key at `~/.config/sops/age/keys.txt` (override via `SOPS_AGE_KEY_FILE`). `nix-provision` runs `nixos-anywhere` with `--build-on remote`, partitions disks via `disko`, and seeds `/var/lib/sops-nix/key.txt` (`0600`):

```sh
nix-provision <host> [target] [nixos-anywhere args...]

# Examples:
nix-provision ser5
nix-provision ser5 nixos@192.168.20.121
nix-provision wireguard nixos@8.231.220.115
```

See [nix/hosts/wireguard/README.md](nix/hosts/wireguard/README.md) for GCP OpenTofu provisioning of `wireguard`.

### Deploying Updates (`colmena` / `nix-deploy`)

Fleet deployments are managed with `colmena` (`nix/colmena.nix`) with `buildOnTarget = true`:

| Host(s) | Tags |
| --- | --- |
| `ser5`, `ser5max`, `ser8` | `@k8s`, `@home` |
| `sprite` | `@parents` |
| `wireguard` | `@vpn` |

```sh
# Rolling deploy across k8s (one node at a time)
colmena apply --on @k8s --parallel 1

# Deploy a single tag or host
colmena apply --on @vpn
colmena apply --on @parents
colmena apply --on ser5

# Build only without switching
colmena build --on @k8s

# Deploy the whole fleet
colmena apply
```

For ad-hoc single-host deploys or custom `--build-host` / target overrides, `nix-deploy` wraps `nixos-rebuild switch --sudo`:

```sh
nix-deploy <host> [target] [nixos-rebuild args...]

# Examples:
nix-deploy wireguard
nix-deploy wireguard --build-host ser8
nix-deploy sprite jump-sprite
```

### Managing Secrets (`sops`)

Fetch the shared age key from 1Password (`op://Personal/sops-age-key/notesPlain`) into `~/.config/sops/age/keys.txt` (`0600`):

```sh
sops-init-key          # skip if key already exists
sops-init-key --force  # overwrite existing key
```

All `*.sops.yaml` files are encrypted with the shared age key defined in `.sops.yaml`.

```sh
# Edit an existing secret
sops nix/hosts/ser8/wireguard.sops.yaml

# Create a new secret without SOPS boilerplate examples
sops -e --filename-override nix/hosts/<host>/wireguard.sops.yaml /dev/stdin <<'EOF' > nix/hosts/<host>/wireguard.sops.yaml
wg_private_key: <key>
EOF
```

### Disposable QEMU Test VMs

Test `nix-provision`, `disko`, and aspects locally on Apple Silicon using Lima QEMU VMs (`nix/hosts/vm-test/lima.yaml`, `nix/hosts/linuxcnc-test/lima.yaml`):

```sh
limactl start --name=vm-test nix/hosts/vm-test/lima.yaml
nix-provision vm-test root@127.0.0.1 --ssh-port 60022 --post-kexec-ssh-port 60022 --ssh-option IdentityFile="$LIMA_HOME/_config/user"
ssh -p 60022 kstone@127.0.0.1
limactl delete -f vm-test
```

## Maintenance & Garbage Collection

Garbage collection runs automatically weekly (`--delete-older-than 30d`), and store deduplication is enabled automatically.

To run maintenance manually:

```sh
# Delete older system generations and collect unreferenced store paths
sudo nix-collect-garbage --delete-older-than 14d

# Or delete ALL previous generations (keeps only active generation)
sudo nix-collect-garbage -d

# Deduplicate identical store files via hardlinks
nix store optimise
```

> **Note on Direnv:** `nix-direnv` keeps project devShells alive as GC roots. To reclaim that space, remove `.direnv` caches before collecting garbage:
>
> ```sh
> find ~/Documents -maxdepth 3 -type d -name ".direnv" -prune -exec rm -rf {} +
> ```

### Fixing Nix Store Issues

```sh
sudo nix-store --verify --check-contents --repair
```

## Development

```sh
# Format all files (nixfmt, deadnix, statix, shfmt, yamlfmt, mdformat, action-validator, ghalint, keep-sorted)
nix fmt

# Run flake checks (formatting, flake.nix sync, SOPS encryption, disko, host evals)
nix flake check

# Regenerate root flake.nix after changing flake-file inputs/outputs
nix run .#write-flake
```

Prebuilt derivations for Linux hosts (e.g. `sops-install-secrets`) are cached on `kevinastone.cachix.org` via `.github/workflows/cache.yaml` after `CI` passes on `master`.

## Alternative: Legacy Dotfiles Script

```sh
yes | ./install.sh
```
