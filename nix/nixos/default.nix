{ lib, pkgs, ... }:
{
  imports = [
    # keep-sorted start
    ./firewall.nix
    ./keyboard.nix
    ./ssh.nix
    ./sudo.nix
    # keep-sorted end
  ];

  options.system.primaryUser = lib.mkOption {
    type = lib.types.str;
    description = "Primary user for single-user services (mirrors nix-darwin's system.primaryUser)";
  };

  config = {
    # Used for backwards compatibility, please read the changelog before changing.
    # https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
    system.stateVersion = "26.11";

    time.timeZone = lib.mkDefault "America/Los_Angeles";

    nix.settings.trusted-users = [
      "root"
      "@wheel"
    ];

    nix.gc.dates = "weekly";

    environment.systemPackages = [
      pkgs.ghostty.terminfo
    ];
  };
}
