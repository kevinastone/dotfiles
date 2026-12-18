{ pkgs, ... }:
{
  imports = [
    # keep-sorted start
    ./firewall.nix
    ./ssh.nix
    ./sudo.nix
    # keep-sorted end
  ];

  # Used for backwards compatibility, please read the changelog before changing.
  # https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion
  system.stateVersion = "26.11";

  nix.settings.trusted-users = [
    "root"
    "@wheel"
  ];

  nix.gc.dates = "weekly";

  environment.systemPackages = [
    pkgs.ghostty.terminfo
  ];
}
