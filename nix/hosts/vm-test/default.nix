{ config, inputs, ... }:
let
  inherit (import ../_lib.nix { inherit inputs; }) mkNixosSystem;
  hostName = "vm-test";
in
{
  flake.nixosConfigurations.${hostName} = mkNixosSystem {
    inherit hostName;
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
