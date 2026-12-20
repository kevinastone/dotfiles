# Home Kubernetes Cluster (`k8s`)

Three-node HA `kubeadm` control-plane + worker cluster on NixOS (`x86_64-linux`, CRI-O, Cilium without `kube-proxy`, Keepalived + HAProxy VIP).

| Node | VLAN 120 IP | Keepalived Priority |
| --- | --- | --- |
| `ser8` | `192.168.120.8/23` | `150` |
| `ser5max` | `192.168.120.6/23` | `140` |
| `ser5` | `192.168.120.7/23` | `130` |

- **Control-plane endpoint (VIP):** `192.168.120.3:16443`
- **Network:** VLAN `120` on `enp1s0` (gateway `192.168.120.1`)

## Provisioning a Node

Boot the host from the official NixOS Minimal `x86_64` ISO (e.g. via USB or GL-KVM virtual CD-ROM). On the installer console, note its IP and set a temporary password for `nixos`:

```sh
ip -br addr
passwd
```

From the `dotfiles` devShell, partition the disk (`disko`), install NixOS, and seed `/var/lib/sops-nix/key.txt`:

```sh
nix-provision <host> nixos@<installer-ip>
```

Unmount the ISO once it reboots, then verify networking and services:

```sh
ssh <host> 'ip -br addr; ip route; systemctl is-active crio keepalived haproxy iscsid vector'
```

## Cluster PKI & Static Join Token (`sops-nix`)

The four long-lived cluster trust roots (`ca.{crt,key}`, `front-proxy-ca.{crt,key}`, `etcd/ca.{crt,key}`, `sa.{pub,key}`), the CA cert hash, and a static `--ttl 0` bootstrap token are stored encrypted in `nix/clusters/k8s/pki.sops.yaml`. On each control-plane node:

- NixOS activation copies the trust roots as regular files into `/etc/kubernetes/pki/` (`kubeadm` still generates and renews all 1-year leaf certs automatically).
- `sops-nix` renders `/run/secrets/kubeadm-init.yaml` and `/run/secrets/kubeadm-join.yaml` (`0400`) in tmpfs.

## Bootstrapping a Fresh Cluster

On the first control-plane node (e.g. `ser8`), run:

```sh
sudo k8s-init
```

This runs `kubeadm init` using `/run/secrets/kubeadm-init.yaml` (which sets `advertiseAddress`, `controlPlaneEndpoint`, `taints: []`, worker label, static join token, and skips `kube-proxy`) and removes `node.kubernetes.io/exclude-from-external-load-balancers-`.

## Joining Control-Plane Nodes

Once `nix-provision <host>` finishes booting with `/var/lib/sops-nix/key.txt`, SSH to the node and run:

```sh
sudo k8s-join
```

This runs `kubeadm join --config /run/secrets/kubeadm-join.yaml` against `192.168.120.3:16443` and removes `node.kubernetes.io/exclude-from-external-load-balancers-`.

## Updates

```sh
# Rolling deploy across all three nodes (one at a time)
colmena apply --on @k8s --parallel 1

# Or deploy a single node
colmena apply --on ser5
```

## Upgrading Kubernetes

Because `pkgs.kubernetes` bundles `kubeadm`, `kubelet`, and `kubectl` together, minor upgrades (`1.37.x` → `1.38.x`) should be rolled one node at a time starting with the primary control-plane node so `kubelet` is never newer than `kube-apiserver`:

1. Check the upgrade plan:

   ```sh
   ssh ser8 'sudo kubeadm upgrade plan'
   ```

1. Upgrade the first control-plane node (`ser8`):

   ```sh
   kubectl drain ser8 --ignore-daemonsets --delete-emptydir-data
   colmena apply --on ser8
   ssh ser8 'sudo kubeadm upgrade apply v1.38.x'
   kubectl uncordon ser8
   ```

1. Upgrade the remaining control-plane nodes one at a time (`ser5max`, then `ser5`):

   ```sh
   kubectl drain ser5max --ignore-daemonsets --delete-emptydir-data
   colmena apply --on ser5max
   ssh ser5max 'sudo kubeadm upgrade node'
   kubectl uncordon ser5max
   ```
