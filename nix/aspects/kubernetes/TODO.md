# Kubernetes Aspect TODO

Ideas collected while migrating `ser5`, `ser5max`, and `ser8` to NixOS and reviewing `naktis-labs/skal`.

## Completed

- [x] **1. Kubelet Hardening & Explicit `--node-ip`** (`kpquvywo`)
  - Set `Delegate = true`, `KillMode = "process"`, and `OOMScoreAdjust = -999` on `systemd.services.kubelet` in [default.nix](default.nix).
  - Pass `--node-ip=${nodeAddress}` via `KUBELET_EXTRA_ARGS` in [control-plane.nix](control-plane.nix) so dual-NIC hosts (`enp1s0` vs `enp1s0.120`) always bind their VLAN 120 IP.
  - Made `cluster-ip` a sibling include in [../../clusters/k8s/default.nix](../../clusters/k8s/default.nix) to avoid `@args` / `removeAttrs`.
- [x] **2. Declarative `kubeadm` v1beta4 Config** (`lvtkmqvr`)
  - Upgraded `/etc/kubeadm.yaml` in [control-plane.nix](control-plane.nix) to `kubeadm.k8s.io/v1beta4` with `InitConfiguration` (`advertiseAddress`, `taints: []`, `node-labels`, `skipPhases: ["addon/kube-proxy"]`) and `ClusterConfiguration` (`controlPlaneEndpoint: 192.168.120.3:16443`, v1beta4 `extraArgs`).
- [x] **3. Graceful Node Shutdown (`systemd-logind`)** (`supqzpkv`)
  - Enabled `services.logind` with `InhibitDelayMaxSec = 65` and ordered `kubelet` after `systemd-logind.service` in [default.nix](default.nix).
  - Added `KubeletConfiguration` (`shutdownGracePeriod: 60s`, `shutdownGracePeriodCriticalPods: 30s`) to `/etc/kubeadm.yaml` in [control-plane.nix](control-plane.nix).

## Deferred

### 4. Kubernetes Version Pinning

**Current state:** `pkgs.kubernetes` and `pkgs.cri-o` track `nixpkgs-unstable` (`1.37.4` / `1.37.5`).

**Decision:** Deferred until we evaluate and gain confidence in a third-party versioned Kubernetes package flake (e.g. `Zariel/kubernetes.nix` providing `pkgs.kubernetes_1_37` / `1_38`).

## Planned

### 5. SOPS-Backed Cluster PKI + Static Join Token + Local Helper

**Current state:** `kubeadm init` / `kubeadm join`, cert uploads, etcd member removal, and removing `node.kubernetes.io/exclude-from-external-load-balancers-` are run manually (see [../../clusters/k8s/README.md](../../clusters/k8s/README.md)).

**Plan:**

- **Cluster PKI in `sops-nix`:** Store the 4 long-lived trust roots in `*.sops.yaml` (10-year CAs + non-expiring SA key; `kubeadm` continues managing all 1-year leaf certs per node) and provision them to `/etc/kubernetes/pki/`:
  - `ca.{crt,key}`
  - `front-proxy-ca.{crt,key}`
  - `etcd/ca.{crt,key}`
  - `sa.{pub,key}`
  - *(For the existing live cluster, export the current 4 pairs once into `*.sops.yaml` rather than generating new ones.)*
- **Static `--ttl 0` bootstrap token in `sops-nix`:** Render a `v1beta4` `JoinConfiguration` via `sops.templates."kubeadm-join.yaml"` (with `192.168.120.3:16443`, `advertiseAddress`, `taints: []`, and `node-role.kubernetes.io/worker=`) so joining never needs `upload-certs` or `--certificate-key`.
- **Explicit local devShell helper (`k8s-init` / `k8s-join`):** Drive `kubeadm init` / `kubeadm join` and post-join `kubectl label` (`exclude-from-external-load-balancers-`) explicitly from the workstation rather than via a headless boot-time systemd unit — eliminates split-brain risk while keeping joins to a single command.

## Intentionally Skipped (from `skal`)

- **Replacing `cri-o` with `containerd` + `nix-snapshotter`:** Adds runtime/image complexity without a current need; `cri-o 1.37.5` is working cleanly.
- **Single-node control plane model:** Our 3-node HA Keepalived + HAProxy setup is already stronger for this cluster.
- **Replacing `kubeadm`-managed `KubeletConfiguration`:** Keeping `kubeadm` in charge of `/var/lib/kubelet/config.yaml` keeps multi-node `kubeadm upgrade` simpler.
