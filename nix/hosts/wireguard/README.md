# WireGuard VPN Server (`wireguard`)

NixOS `x86_64-linux` WireGuard hub on Google Compute Engine (Always Free `e2-micro`, `us-west1`) with a static external IPv4 and Cloudflare DNS (`wireguard.kevinastone.com`) managed by OpenTofu.

## Provisioning from Scratch

Authenticate with GCP (`nix/hosts/wireguard/.envrc` loads `CLOUDFLARE_API_TOKEN` from 1Password automatically after `direnv allow`):

```sh
gcloud auth application-default login
cd nix/hosts/wireguard
direnv allow
```

Create the VM as `e2-small` (2 GiB RAM) for the initial `nixos-anywhere` kexec bootstrap (also reserves the static IP and sets the `wireguard.kevinastone.com` Cloudflare `A` record):

```sh
tofu init
tofu apply -var machine_type=e2-small
```

Provision NixOS (partitions `/dev/sda` via `disko` and seeds `/var/lib/sops-nix/key.txt` automatically):

```sh
IP=$(tofu output -raw public_ip)
cd ../../..
nix-provision wireguard kstone@"$IP"
```

Resize back down to Always Free `e2-micro` (keeps the disk, static IP, and DNS record):

```sh
cd nix/hosts/wireguard
tofu apply
```

Verify WireGuard and peers:

```sh
ssh wireguard.kevinastone.com 'sudo wg show; ip addr show wg0'
```

## Updates

Build on an `x86_64-linux` host (e.g. `ser8`) or directly on the VM (uses `kevinastone.cachix.org` + `zramSwap`):

```sh
nixos-rebuild switch --flake .#wireguard \
  --target-host wireguard.kevinastone.com \
  --build-host wireguard.kevinastone.com \
  --sudo
```
