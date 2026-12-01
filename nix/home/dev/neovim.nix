{
  programs.nixvim = {
    plugins.treesitter = {
      enable = true;
      settings.highlight.enable = true;
    };

    plugins.lsp = {
      enable = true;
      servers = {
        # keep-sorted start
        bashls.enable = true;
        fish_lsp.enable = true;
        jsonls.enable = true;
        lua_ls.enable = true;
        taplo.enable = true;
        yamlls.enable = true;
        # keep-sorted end
      };
    };
  };
}
