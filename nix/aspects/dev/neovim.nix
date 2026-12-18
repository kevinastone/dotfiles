{
  flake.aspects.dev.homeManager =
    { config, lib, ... }:
    {
      programs.nixvim = {
        plugins.hunk.enable = true;
        plugins.web-devicons.enable = true;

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

      programs.jujutsu.settings =
        lib.mkIf (config.programs.nixvim.enable && config.programs.jujutsu.enable)
          {
            ui.diff-editor = "hunk";
            merge-tools.hunk = {
              program = "nvim";
              edit-args = [
                "-c"
                "HunkDiffEditor $left $right $output"
              ];
            };
          };
    };
}
