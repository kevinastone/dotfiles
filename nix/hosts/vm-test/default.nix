{ config, inputs, ... }:
let
  inherit (import ../_lib.nix { inherit inputs; }) mkNixosSystem;
in
{
  flake.nixosConfigurations.vm-test = mkNixosSystem {
    system = "aarch64-linux";
    hostName = "vm-test";

    users.kstone = with config.flake.aspects; [
      # keep-sorted start
      catppuccin
      home
      # keep-sorted end
    ];

    modules = [
      inputs.disko.nixosModules.disko
      {
        networking.useDHCP = true;

        boot.loader.systemd-boot.enable = true;
        boot.loader.efi.canTouchEfiVariables = true;
        boot.initrd.availableKernelModules = [
          "virtio_blk"
          "virtio_net"
          "virtio_pci"
          "virtio_scsi"
        ];

        disko.devices.disk.main = {
          type = "disk";
          device = "/dev/vda";
          content = {
            type = "gpt";
            partitions = {
              ESP = {
                size = "512M";
                type = "EF00";
                content = {
                  type = "filesystem";
                  format = "vfat";
                  mountpoint = "/boot";
                  mountOptions = [ "umask=0077" ];
                };
              };
              root = {
                size = "100%";
                content = {
                  type = "filesystem";
                  format = "ext4";
                  mountpoint = "/";
                };
              };
            };
          };
        };
      }
    ];
  };
}
