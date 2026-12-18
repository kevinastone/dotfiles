{
  flake.aspects.dev.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.nushell ];

      programs.nixvim.plugins.lsp.servers.nushell.enable = true;

      programs.zed-editor.extensions = [
        "nu"
      ];
    };
}
