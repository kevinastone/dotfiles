{ config, inputs, ... }:
let
  inherit (import ../_lib.nix { inherit inputs; }) mkNixosSystem;
in
{
  flake.nixosConfigurations.vm-test = mkNixosSystem {
    system = "aarch64-linux";
    hostName = "vm-test";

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
