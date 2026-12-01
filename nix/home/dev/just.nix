{ pkgs, ... }:
{
  home.packages = with pkgs; [
    just
  ];

  programs.nixvim.plugins.lsp.servers.just.enable = true;
}
