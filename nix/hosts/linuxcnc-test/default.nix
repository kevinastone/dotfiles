{ config, inputs, ... }:
let
  inherit (import ../_lib.nix { inherit inputs; }) mkNixosSystem withLima;
  hostName = "linuxcnc-test";
in
withLima { inherit config hostName; } {
  flake.nixosConfigurations.${hostName} = mkNixosSystem {
    inherit hostName;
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
