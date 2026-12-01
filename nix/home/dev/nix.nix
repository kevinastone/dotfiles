{ pkgs, ... }:
{
  home.packages = with pkgs; [
    nixfmt
    nil
    nixd
  ];

  programs.neovim.lspServers = [
    "nil_ls"
    "nixd"
  ];
}
