{
  lib,
  pkgs,
  hostPlatform,
  ...
}:
{
  imports = [
    # keep-sorted start
    ./antigravity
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
  ]
  ++ lib.optionals hostPlatform.isDarwin [
    ./darwin
  ];

  home.packages = with pkgs; [
    # keep-sorted start
    cyberduck
    duckdb
    # keep-sorted end
  ];
}
