{ pkgs, ... }:
{
  home.packages = with pkgs; [
    nushell
  ];

  programs.nixvim.plugins.lsp.servers.nushell.enable = true;

  programs.zed-editor.extensions = [
    "nu"
  ];
}
