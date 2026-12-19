{
  flake.aspects.hardware.provides = {
    amd.nixos = {
      key = "nix/aspects/hardware.nix#amd";

      boot.initrd.availableKernelModules = [
        "ahci"
        "nvme"
        "sd_mod"
        "usbhid"
        "xhci_pci"
      ];
      boot.kernelModules = [
        "kvm-amd"
      ];

      hardware.cpu.amd.updateMicrocode = true;
      hardware.enableRedistributableFirmware = true;
    };

    virtio.nixos = {
      key = "nix/aspects/hardware.nix#virtio";

      boot.initrd.availableKernelModules = [
        "virtio_blk"
        "virtio_net"
        "virtio_pci"
        "virtio_scsi"
      ];
    };

    ec2.nixos =
      { modulesPath, ... }:
      {
        key = "nix/aspects/hardware.nix#ec2";
        imports = [
          "${modulesPath}/virtualisation/amazon-image.nix"
        ];

        ec2.efi = true;
      };
  };
}
