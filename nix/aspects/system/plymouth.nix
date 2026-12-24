{
  flake.aspects.plymouth.nixos =
    { lib, ... }:
    {
      key = "nix/aspects/system/plymouth.nix#nixos";

      boot = {
        plymouth.enable = true;

        # Silent boot so kernel/initrd logs don't flash over the splash screen
        # (press Esc during boot to view logs)
        consoleLogLevel = 3;
        kernelParams = [
          "quiet"
          "splash"
          "boot.shell_on_fail"
          "udev.log_priority=3"
          "rd.systemd.show_status=auto"
        ];
        loader.timeout = lib.mkDefault 0;
      };
    };
}
