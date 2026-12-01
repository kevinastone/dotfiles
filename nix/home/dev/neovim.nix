{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.neovim;
in
{
  options.programs.neovim.lspServers = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "List of nvim-lspconfig server names to enable via vim.lsp.enable.";
  };

  config = {
    programs.neovim.plugins =
      with pkgs.vimPlugins;
      [
        {
          plugin = nvim-treesitter.withAllGrammars;
          type = "lua";
          config = ''
            vim.api.nvim_create_autocmd("FileType", {
              callback = function()
                pcall(vim.treesitter.start)
              end,
            })
          '';
        }
      ]
      ++ lib.optionals (cfg.lspServers != [ ]) [
        {
          plugin = nvim-lspconfig;
          type = "lua";
          config = ''
            vim.lsp.enable(${lib.generators.toLua { } cfg.lspServers})
          '';
        }
      ];
  };
}
