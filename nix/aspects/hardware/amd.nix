{
  flake.aspects.hardware.provides.amd.nixos = {
    key = "nix/aspects/hardware/amd.nix#nixos";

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
}
