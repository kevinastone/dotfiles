{ pkgs, ... }:
{
  imports = [
    # keep-sorted start
    ./vim.nix
    ./zed.nix
    # keep-sorted end
  ];

  home.packages = with pkgs; [
    nixfmt
    nil
    nixd
  ];
}
