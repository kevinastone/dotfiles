{
  flake.aspects.disable-boost.nixos = {
    systemd.tmpfiles.rules = [
      "w /sys/devices/system/cpu/cpufreq/boost - - - - 0"
    ];
  };
}
