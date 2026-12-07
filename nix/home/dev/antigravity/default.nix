{ ... }:
{
  imports = [
    ./antigravity-hub.nix
    ./config
  ];

  programs.antigravity-cli = {
    enable = true;
    mutableSettings = true;
  };
}
