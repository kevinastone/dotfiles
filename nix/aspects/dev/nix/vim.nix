{
  flake.aspects.dev.homeManager = {
    programs.nixvim.plugins.lsp.servers = {
      nil_ls.enable = true;
      nixd.enable = true;
    };
  };
}
