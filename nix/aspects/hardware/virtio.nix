{
  flake.aspects.hardware.provides.virtio.nixos = {
    key = "nix/aspects/hardware/virtio.nix#nixos";

    boot.initrd.availableKernelModules = [
      "virtio_blk"
      "virtio_net"
      "virtio_pci"
      "virtio_scsi"
    ];
  };
}
