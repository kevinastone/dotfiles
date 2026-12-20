{
  flake.aspects.hardware.provides.gce.nixos =
    { modulesPath, ... }:
    {
      key = "nix/aspects/hardware/gce.nix#nixos";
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
}
