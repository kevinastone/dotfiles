{
  flake.aspects.dev.homeManager = {
    programs.nixvim.plugins.lsp.servers = {
      ruff.enable = true;
      ty.enable = true;
    };
  };
}
