{
  flake.aspects.bluetooth.nixos = {
    key = "nix/aspects/bluetooth.nix#nixos";

    hardware.bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings = {
        General = {
          DiscoverableTimeout = 0;
          PairableTimeout = 0;
        };
      };
    };
  };
}
