{
  lib,
  pkgs,
  ...
}:
{
  imports = [
    # keep-sorted start
    ./antigravity
    ./colima.nix
    ./docker.nix
    ./fonts.nix
    ./github.nix
    ./javascript
    ./just.nix
    ./mise.nix
    ./neovim.nix
    ./nix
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

  homebrew.casks = lib.optionals pkgs.stdenv.hostPlatform.isDarwin [
    # keep-sorted start
    "balenaetcher"
    "raspberry-pi-imager"
    # keep-sorted end
  ];
}
