{
  flake.aspects.dev.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.just ];

      programs.nixvim.plugins.lsp.servers.just.enable = true;
    };
}
