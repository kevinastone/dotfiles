# WireGuard VPN Server (`wireguard`)

NixOS `x86_64-linux` WireGuard hub on Google Compute Engine (Always Free `e2-micro`, `us-west1`) with a static external IPv4.

## Initial Provisioning

Authenticate with GCP (from inside the `nix develop` / `direnv` shell; `nix/hosts/wireguard/.envrc` loads `CLOUDFLARE_API_TOKEN` from 1Password automatically after `direnv allow`):

```sh
gcloud auth application-default login
cd nix/hosts/wireguard
direnv allow
```

Create the VM as `e2-small` (2 GiB RAM) for the initial `nixos-anywhere` kexec bootstrap (this also manages the `wireguard.kevinastone.com` Cloudflare `A` record):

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

Resize back down to Always Free `e2-micro` (keeps the disk and static IP):

```sh
cd nix/hosts/wireguard
tofu apply
```

Verify WireGuard and peers (root SSH is disabled after provisioning):

```sh
ssh kstone@"$IP" 'sudo wg show; ip addr show wg0'
```

## DNS Cutover

1. Update the `wireguard.kevinastone.com` DNS `A` record to the new static IP.
1. Keep any previous VPN server running until remote NAT'd peers (e.g. `sprite`) have re-resolved DNS and reconnected to the new IP.
1. Verify recent handshakes from all peers with `ssh kstone@wireguard.kevinastone.com 'sudo wg show'`.

## Subsequent Updates

Build on an `x86_64-linux` host (e.g. `ser8`) or directly on the VM (with `zramSwap`):

```sh
nixos-rebuild switch --flake .#wireguard \
  --target-host kstone@wireguard.kevinastone.com \
  --build-host kstone@wireguard.kevinastone.com \
  --sudo
```
