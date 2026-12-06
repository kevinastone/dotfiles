{ ... }:
{
  imports = [
    ./antigravity-hub.nix
    ./permissions
  ];

  programs.antigravity-cli = {
    enable = true;
    mutableSettings = true;
  };
}
