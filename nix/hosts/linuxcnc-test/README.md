# LinuxCNC Test VM (`linuxcnc-test`)

Disposable `aarch64-linux` NixOS VM running on macOS via Lima (`nixos-lima` + QEMU) with XFCE autologin, VNC display, Google Chrome, Samba (`gcode` share), `mesaflash`, and `linuxcnc` (`uspace` + setuid `rtapi_app`).

## Quick Start

Start the VM (boots `nixos-lima` directly with VNC enabled — no Debian bootstrap or `kexec`):

```sh
limactl start --name=linuxcnc-test nix/hosts/linuxcnc-test/lima.yaml
```

Deploy the `linuxcnc-test` NixOS configuration onto the VM:

```sh
NIX_SSHOPTS="-F ~/.local/share/lima/linuxcnc-test/ssh.config" \
  nix-deploy linuxcnc-test lima-linuxcnc-test
```

Reboot once after the initial deploy so the new kernel parameters (`preempt=full threadirqs`) and LightDM autologin take effect:

```sh
limactl stop linuxcnc-test && limactl start linuxcnc-test
```

## Connecting to the GUI (VNC)

Lima starts a local VNC server on `127.0.0.1:5900` with a generated password stored at `~/.local/share/lima/linuxcnc-test/vncpassword`.

Open it directly in macOS Screen Sharing (cursor glides in and out without capturing, unlike QEMU's `cocoa` window):

```sh
open "vnc://:$(cat ~/.local/share/lima/linuxcnc-test/vncpassword)@127.0.0.1:5900"
```

If port `5900` is already in use, Lima automatically picks the next free display (`5901`–`5909`) and writes it to `~/.local/share/lima/linuxcnc-test/vncdisplay`.

To copy the VNC password for another VNC client:

```sh
pbcopy < ~/.local/share/lima/linuxcnc-test/vncpassword
```

## Shell & Testing LinuxCNC

Open a shell in the VM:

```sh
limactl shell linuxcnc-test
```

Verify `mesaflash` and setuid `rtapi_app` (using `LINUXCNC_FORCE_REALTIME=1` to exercise the POSIX realtime path on a non-`PREEMPT_RT` VM kernel):

```sh
mesaflash --version
printf 'loadrt threads name1=t1 period1=1000000\nshow comp\nunload all\n' | LINUXCNC_FORCE_REALTIME=1 halrun -I
```

Launch the AXIS simulator from XFCE (**Applications → CNC → LinuxCNC**) or from the shell onto the VNC display:

```sh
mkdir -p ~/linuxcnc/configs/sim.axis ~/linuxcnc/nc_files
cp -r /run/current-system/sw/share/doc/linuxcnc/examples/sample-configs/sim/axis/* ~/linuxcnc/configs/sim.axis/
chmod -R u+w ~/linuxcnc/configs/sim.axis
DISPLAY=:0 linuxcnc ~/linuxcnc/configs/sim.axis/axis.ini
```

## Lifecycle

```sh
# Stop / start (preserves disk & Nix store)
limactl stop linuxcnc-test
limactl start linuxcnc-test

# Incremental NixOS updates
NIX_SSHOPTS="-F ~/.local/share/lima/linuxcnc-test/ssh.config" \
  nix-deploy linuxcnc-test lima-linuxcnc-test

# Tear down completely
limactl delete -f linuxcnc-test
```
