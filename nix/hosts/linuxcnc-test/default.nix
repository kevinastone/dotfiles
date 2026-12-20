{ config, ... }:
{
  hosts.nixos.linuxcnc-test = {
    system = "aarch64-linux";
    lima.enable = true;

    aspects = with config.flake.aspects; [
      # keep-sorted start
      bluetooth
      linuxcnc
      networkd
      # keep-sorted end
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
      sublime
      xfce4._.autologin
      # keep-sorted end
    ];
  };
}
