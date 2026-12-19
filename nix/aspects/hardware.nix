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

    intel.nixos =
      { pkgs, ... }:
      {
        key = "nix/aspects/hardware.nix#intel";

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

    gce.nixos =
      { modulesPath, ... }:
      {
        key = "nix/aspects/hardware.nix#gce";
        imports = [
          "${modulesPath}/profiles/qemu-guest.nix"
        ];

        boot.initrd.availableKernelModules = [
          "virtio_net"
          "virtio_pci"
          "virtio_scsi"
        ];
        boot.kernelParams = [ "console=ttyS0" ];

        # GCE VPC uses a 1460-byte MTU
        systemd.network.networks."40-wired".linkConfig.MTUBytes = 1460;

        networking.extraHosts = ''
          169.254.169.254 metadata.google.internal metadata
        '';
        networking.timeServers = [ "metadata.google.internal" ];
      };
  };
}
