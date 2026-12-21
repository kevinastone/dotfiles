{ config, ... }:
{
  hosts.nixos.vm-test = {
    system = "aarch64-linux";

    aspects = with config.flake.aspects; [
      # keep-sorted start
      (disko._.single-disk "/dev/vda")
      hardware._.virtio
      networkd
      wifi
      # keep-sorted end
    ];

    users.kstone = with config.flake.aspects; [
      # keep-sorted start
      catppuccin
      home
      # keep-sorted end
    ];
  };
}
