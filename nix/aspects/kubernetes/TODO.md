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
- [x] **4. Kubernetes & CRI-O Version Pinning**
  - Added pinned `kubernetes` (`1.37.4`, plus derived `kubectl`) and `cri-o` (`1.37.5`) overlays/packages in [../../packages/kubernetes.nix](../../packages/kubernetes.nix) and [../../packages/cri-o.nix](../../packages/cri-o.nix) (`vendorHash = null`).
  - Applied overlays in [default.nix](default.nix) and [cri-o.nix](cri-o.nix), and wired `config.packages.{kubernetes,cri-o}` into [../../cache.nix](../../cache.nix) for `kevinastone.cachix.org`.
- [x] **5. SOPS-Backed Cluster PKI + Static Join Token + Node Helpers**
  - Added `pkiSopsFile` support in [pki.nix](pki.nix) / [control-plane.nix](control-plane.nix): copies the 4 long-lived CA/SA pairs as real files via `system.activationScripts.k8s-pki`, renders `/run/secrets/kubeadm-{init,join}.yaml` via `sops.templates`, and installs Nushell `k8s-init` / `k8s-join` helpers directly on control-plane nodes.
  - Updated [../../clusters/k8s/README.md](../../clusters/k8s/README.md).
  - Remaining one-time operator step: populate `nix/clusters/k8s/pki.sops.yaml` and deploy via `colmena apply --on @k8s --parallel 1`.

## Intentionally Skipped (from `skal`)

- **Replacing `cri-o` with `containerd` + `nix-snapshotter`:** Adds runtime/image complexity without a current need; `cri-o 1.37.5` is working cleanly.
- **Single-node control plane model:** Our 3-node HA Keepalived + HAProxy setup is already stronger for this cluster.
- **Replacing `kubeadm`-managed `KubeletConfiguration`:** Keeping `kubeadm` in charge of `/var/lib/kubelet/config.yaml` keeps multi-node `kubeadm upgrade` simpler.
