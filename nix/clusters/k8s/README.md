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

## Bootstrapping a Fresh Cluster

On the first control-plane node (e.g. `ser8`), initialize the cluster using the generated `/etc/kubeadm.yaml`:

```sh
sudo kubeadm init --config /etc/kubeadm.yaml --skip-phases=addon/kube-proxy
```

Remove control-plane taints and apply worker labels (`/root/.kube/config` is symlinked to `/etc/kubernetes/admin.conf` automatically via `systemd.tmpfiles`):

```sh
kubectl taint node --all node-role.kubernetes.io/control-plane-
kubectl label node --all node-role.kubernetes.io/worker=
kubectl label node --all node.kubernetes.io/exclude-from-external-load-balancers-
```

## Joining Control-Plane Nodes

On an existing control-plane node (e.g. `ser8`), upload fresh certificates and print a join command:

```sh
ssh ser8 'CERT_KEY=$(sudo kubeadm init phase upload-certs --upload-certs | tail -n 1) && sudo kubeadm token create --print-join-command --certificate-key "$CERT_KEY"'
```

Run the printed command on the new node with `sudo` and its VLAN 120 IP as `--apiserver-advertise-address`:

```sh
ssh <host> 'sudo kubeadm join 192.168.120.3:16443 --token <token> --discovery-token-ca-cert-hash <hash> --control-plane --certificate-key <cert-key> --apiserver-advertise-address=<node-ip>'
```

Untaint and label the newly joined node so it schedules workloads and participates in LoadBalancer services:

```sh
kubectl taint node <host> node-role.kubernetes.io/control-plane-
kubectl label node <host> node-role.kubernetes.io/worker=
kubectl label node <host> node.kubernetes.io/exclude-from-external-load-balancers-
```

## Updates

```sh
# Rolling deploy across all three nodes (one at a time)
colmena apply --on @k8s --parallel 1

# Or deploy a single node
colmena apply --on ser5
```
