{ config, ... }:
{
  hosts.nixos.linuxcnc = {
    system = "x86_64-linux";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (disko._.single-disk "/dev/nvme0n1")
      bluetooth
      hardware._.intel
      linuxcnc
      realtime._.kernel
      wifi
      # keep-sorted end
      (networkd._.static {
        match = "en* eth*";
        address = "10.10.10.1/24";
      })
      (samba._.share {
        name = "gcode";
        path = "/home/kstone/linuxcnc/nc_files";
        comment = "LinuxCNC G-Code files";
        readOnly = false;
        guestOk = true;
      })
    ];

    users.kstone = with config.flake.aspects; [
      # keep-sorted start
      chrome
      home
      onepassword
      plasma._.autologin
      sublime
      # keep-sorted end
    ];
  };
}
