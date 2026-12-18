{
  flake.aspects.dev.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.typescript ];

      programs.nixvim.plugins.lsp.servers.ts_ls.enable = true;
    };
}
