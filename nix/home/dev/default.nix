{ pkgs, ... }:
{
  imports = [
    # keep-sorted start
    ./antigravity
    ./colima.nix
    ./docker.nix
    ./fonts.nix
    ./javascript
    ./just.nix
    ./mise.nix
    ./neovim.nix
    ./nix.nix
    ./nushell.nix
    ./python
    # keep-sorted end
  ];

  home.packages = with pkgs; [
    # keep-sorted start
    cyberduck
    duckdb
    # keep-sorted end
  ];
}
