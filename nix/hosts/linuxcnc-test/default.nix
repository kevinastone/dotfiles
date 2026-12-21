{ config, ... }:
{
  hosts.nixos.linuxcnc-test = {
    imports = [ config.hosts.mixins.lima ];
    system = "aarch64-linux";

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
      plasma._.autologin
      sublime
      # keep-sorted end
    ];
  };
}
