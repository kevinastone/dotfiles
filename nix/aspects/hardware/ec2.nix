{
  flake.aspects.hardware.provides.ec2.nixos =
    { modulesPath, ... }:
    {
      key = "nix/aspects/hardware/ec2.nix#nixos";
      imports = [
        "${modulesPath}/virtualisation/amazon-image.nix"
      ];

      ec2.efi = true;
    };
}
