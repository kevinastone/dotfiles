{
  flake.aspects.pipewire.nixos = {
    key = "nix/aspects/system/pipewire.nix#nixos";

    security.rtkit.enable = true;

    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      wireplumber.enable = true;
    };
  };
}
