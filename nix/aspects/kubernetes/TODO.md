# Kubernetes Aspect TODO

Ideas collected while migrating `ser5`, `ser5max`, and `ser8` to NixOS and reviewing `naktis-labs/skal`.

## 1. Kubelet Hardening & Explicit `--node-ip`

**Current state:** `systemd.services.kubelet` in [default.nix](default.nix) does not set `Delegate`, `KillMode`, `OOMScoreAdjust`, or `--node-ip`.

**Proposed:**

- Set `Delegate = true`, `KillMode = "process"`, and `OOMScoreAdjust = -999` on `systemd.services.kubelet`.
- Pass `--node-ip=${nodeAddress}` (from `k8sCluster.nodes.${hostName}.address`) so dual-NIC hosts (`enp1s0` vs `enp1s0.120`) never pick the wrong interface.

**Value / Risk:** High value, low risk. Especially important so restarting `kubelet` during `colmena apply` doesn't kill running pods.

## 2. Declarative `kubeadm` v1beta4 Config (`InitConfiguration` + `JoinConfiguration`)

**Current state:** [control-plane.nix](control-plane.nix) only renders a `v1beta3` `ClusterConfiguration`. Operators still pass `--apiserver-advertise-address`, `--skip-phases=addon/kube-proxy`, and run manual `kubectl taint` / `kubectl label` commands.

**Proposed:**

- Upgrade `/etc/kubeadm.yaml` to `kubeadm.k8s.io/v1beta4`.
- Include `InitConfiguration` with:
  - `localAPIEndpoint.advertiseAddress = nodeAddress`
  - `nodeRegistration.taints = [ ]`
  - `nodeRegistration.kubeletExtraArgs` for `node-labels` (`node-role.kubernetes.io/worker=""`)
  - `skipPhases = [ "addon/kube-proxy" ]`
- Keep `controlPlaneEndpoint = "${vip}:${toString frontendPort}"` (`192.168.120.3:16443`) in `ClusterConfiguration`.
- *(Note: `node.kubernetes.io/exclude-from-external-load-balancers-` still needs a post-join `kubectl label` or `ExecStartPost`.)*

**Value / Risk:** High value, low risk. Eliminates most manual flags on fresh bootstrap and re-joins.

## 3. Graceful Node Shutdown (`systemd-logind`)

**Current state:** Not explicitly configured; `kubelet` falls back to default/runtime behavior on shutdown.

**Proposed:**

- Enable `services.logind` and set `services.logind.settings.Login.InhibitDelayMaxSec` declaratively (e.g. `65`s for a `60`s kubelet budget).
- Configure `shutdownGracePeriod` and `shutdownGracePeriodCriticalPods` in `kubelet` config (e.g. `60s` / `30s`) so `colmena` / host reboots drain pods cleanly.

**Value / Risk:** Medium-high value, low risk.

## 4. Kubernetes Version Pinning & Identity Guard

**Current state:** `pkgs.kubernetes` and `pkgs.cri-o` track `nixpkgs-unstable` directly (`1.37.4` / `1.37.5`). A `nix flake update` can jump a minor version before `kubeadm upgrade` is run.

**Options:**

- **A. Separate pinned `nixpkgs-k8s` input:** Pin a `nixpkgs` revision strictly for `pkgs.kubernetes` (and optionally `pkgs.cri-o`). Keeps `cache.nixos.org` hits with zero third-party inputs.
- **B. Third-party versioned flake (e.g. `Zariel/kubernetes.nix`):** Provides `pkgs.kubernetes_1_37` / `1_38`. Worth evaluating only if it fetches prebuilt upstream binaries or has a binary cache, and note `cri-o` still tracks `nixpkgs` separately.
- **C. `identity.json` drift guard (from `skal`):** Write a small JSON file recording `nodeName`, `nodeAddress`, and `kubernetesVersion` and assert/check against it on activation to catch accidental minor-version jumps.

**Value / Risk:** High value for avoiding unintended `1.37` → `1.38` jumps.

## 5. Automated `kubeadm` Bootstrap / Join (`skal-bootstrap` pattern)

**Current state:** `kubeadm init` / `kubeadm join` and post-join `kubectl label` are run manually (documented in [../../clusters/k8s/README.md](../../clusters/k8s/README.md)).

**Proposed options:**

- **A. Semi-automated (helper script):** Wrap certificate upload, token creation, `kubeadm join`, and post-join `kubectl` labels into a single CLI helper in the devShell (no long-lived bootstrap secrets in SOPS).
- **B. Fully automated (`systemd.services.kubeadm-bootstrap`):** Oneshot unit guarded by `ConditionPathExists = "!/etc/kubernetes/kubelet.conf"` that runs `kubeadm init` / `kubeadm join` using a SOPS-encrypted token + cert key, plus a `post-join` unit that removes `exclude-from-external-load-balancers`.

**Value / Risk:** Medium value; Option A avoids managing rotating bootstrap tokens in SOPS, while Option B enables zero-touch rebuilds.

## 6. Intentionally Skipped (from `skal`)

- **Replacing `cri-o` with `containerd` + `nix-snapshotter`:** Adds runtime/image complexity without a current need; `cri-o 1.37.5` is working cleanly.
- **Single-node control plane model:** Our 3-node HA Keepalived + HAProxy setup is already stronger for this cluster.
- **Replacing `kubeadm`-managed `KubeletConfiguration`:** Keeping `kubeadm` in charge of `/var/lib/kubelet/config.yaml` keeps multi-node `kubeadm upgrade` simpler.
