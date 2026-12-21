{
  config,
  inputs,
  lib,
  ...
}:
{
  flake-file.inputs.nixos-lima = {
    url = "github:nixos-lima/nixos-lima";
    flake = false;
  };

  hosts.mixins.lima =
    { name, ... }:
    {
      aspects = [ config.flake.aspects.hardware._.lima ];
      targetHost = lib.mkDefault "lima-${name}";
    };

  flake.aspects.hardware.provides.lima.nixos =
    {
      config,
      lib,
      modulesPath,
      ...
    }:
    {
      key = "nix/aspects/hardware/lima.nix#nixos";
      imports = [
        "${modulesPath}/profiles/qemu-guest.nix"
        "${inputs.nixos-lima}/lima-init.nix"
      ];

      services.lima.enable = true;

      # lima-init manages the Lima user and mounts imperatively at boot.
      users.mutableUsers = true;

      # Lima creates the guest user with the macOS UID (501), which is below
      # NixOS's default `uid >= 1000` check in display-manager autologin PAM.
      security.pam.services = {
        lightdm-autologin = lib.mkIf config.services.xserver.displayManager.lightdm.enable {
          rules.auth.lightdm-normal-user.args = lib.mkForce [
            "uid"
            ">="
            "500"
            "quiet"
          ];
        };
        sddm-autologin = lib.mkIf config.services.displayManager.sddm.enable {
          rules.auth.sddm-autologin-user.args = lib.mkForce [
            "uid"
            ">="
            "500"
            "quiet"
          ];
        };
      };

      services.displayManager.sddm.settings.Users.MinimumUid =
        lib.mkIf config.services.displayManager.sddm.enable 500;

      # lima-init creates /etc/ssh/authorized_keys.d with mode 0700 (blocking sshd
      # from reading /etc/ssh/authorized_keys.d/<user> as the user) and writes Lima's
      # key to $LIMA_CIDATA_HOME/.ssh/authorized_keys (/home/<user>.guest on Lima 2.x,
      # /home/<user>.linux on Lima 1.x).
      systemd.tmpfiles.rules = [
        "d /etc/ssh/authorized_keys.d 0755 root root -"
      ];

      services.openssh.authorizedKeysFiles = lib.mkForce [
        "%h/.ssh/authorized_keys"
        "/home/%u.guest/.ssh/authorized_keys"
        "/home/%u.linux/.ssh/authorized_keys"
        "/etc/ssh/authorized_keys.d/%u"
      ];

      # lima-init creates /bin/bash, which causes NixOS's binsh activation script
      # to fail removing /.bin.tmp during nixos-rebuild switch.
      system.activationScripts.binsh.text = lib.mkMerge [
        (lib.mkBefore "rm -rf /.bin.tmp /bin/bash\n")
        (lib.mkAfter "ln -sfn /run/current-system/sw/bin/bash /bin/bash\n")
      ];

      boot = {
        kernelParams = [ "console=tty0" ];
        loader.grub = {
          enable = true;
          device = "nodev";
          efiSupport = true;
          efiInstallAsRemovable = true;
        };
      };

      fileSystems = {
        "/boot" = {
          device = lib.mkForce "/dev/vda1";
          fsType = "vfat";
        };
        "/" = {
          device = "/dev/disk/by-label/nixos";
          autoResize = true;
          fsType = "ext4";
          options = [
            "noatime"
            "nodiratime"
            "discard"
          ];
        };
      };
    };
}
