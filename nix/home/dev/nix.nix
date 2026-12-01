{ pkgs, ... }:
{
  home.packages = with pkgs; [
    nixfmt
    nil
    nixd
  ];

  programs.nixvim.plugins.lsp.servers = {
    nil_ls.enable = true;
    nixd.enable = true;
  };
}
