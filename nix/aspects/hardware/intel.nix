{
  flake.aspects.hardware.provides.intel.nixos =
    { pkgs, ... }:
    {
      key = "nix/aspects/hardware/intel.nix#nixos";

      boot.initrd.availableKernelModules = [
        "ahci"
        "nvme"
        "sd_mod"
        "usbhid"
        "xhci_pci"
      ];
      boot.kernelModules = [
        "kvm-intel"
      ];

      hardware.cpu.intel.updateMicrocode = true;
      hardware.enableRedistributableFirmware = true;
      hardware.graphics.extraPackages = [
        pkgs.intel-media-driver
      ];
    };
}
