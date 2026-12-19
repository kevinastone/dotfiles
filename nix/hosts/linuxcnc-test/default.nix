{ config, inputs, ... }:
let
  inherit (import ../_lib.nix { inherit inputs; }) mkNixosSystem;
  hostName = "linuxcnc-test";
in
{
  flake.nixosConfigurations.${hostName} = mkNixosSystem {
    inherit hostName;
    system = "aarch64-linux";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (disko._.single-disk "/dev/vda")
      bluetooth
      hardware._.virtio
      networkd
      realtime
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
      home
      onepassword
      sublime
      xfce4._.autologin
      # keep-sorted end
    ];
  };
}
