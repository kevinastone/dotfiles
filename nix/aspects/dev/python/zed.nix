{
  flake.aspects.dev.homeManager =
    { pkgs, ... }:
    {
      programs.zed-editor = {
        extraPackages = [ pkgs.python3 ];

        userSettings = {
          languages.Python = {
            language_servers = [
              "ty"
              "ruff"
            ];
            format_on_save = "on";
            formatter = [
              { code_action = "source.organizeImports.ruff"; }
              { code_action = "source.fixAll.ruff"; }
              { language_server.name = "ruff"; }
            ];
          };

          lsp.ruff.initialization_options.settings.lint.extendSelect = [ "I" ];
        };
      };
    };
}
