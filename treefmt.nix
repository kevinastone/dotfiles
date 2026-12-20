{ inputs, ... }:
{
  flake-file.inputs.treefmt-nix = {
    url = "github:numtide/treefmt-nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  imports = [
    inputs.treefmt-nix.flakeModule
  ];

  perSystem =
    { pkgs, ... }:
    {
      treefmt = {
        projectRootFile = ".git/config";

        programs.fish_indent.enable = true;
        # programs.shellcheck.enable = true;

        # Shell formatting
        programs.shfmt = {
          enable = true;
          indent_size = 2;
          simplify = true;
        };

        # Python formatter (for custom modules & helper scripts)
        programs.ruff-format.enable = true;

        # JSON formatter
        programs.biome.enable = true;
        programs.biome.settings.formatter = {
          indentStyle = "space";
          indentWidth = 2;
        };

        # YAML formatter
        programs.yamlfmt.enable = true;
        programs.yamlfmt.excludes = [ "*.sops.yaml" ];
        programs.yamlfmt.settings.formatter = {
          retain_line_breaks_single = true;
        };

        # toml formatter
        programs.taplo.enable = true;

        programs.mdformat.enable = true;

        programs.keep-sorted.enable = true;

        # Nix formatters
        programs.nixfmt.enable = true;
        programs.statix.enable = true;
        programs.deadnix.enable = true;
        settings.formatter = {
          deadnix.priority = 1;
          statix.priority = 2;
          nixfmt.priority = 3;
          nufmt = {
            command = "${pkgs.nufmt}/bin/nufmt";
            includes = [ "*.nu" ];
          };
          action-validator = {
            command = pkgs.lib.getExe pkgs.action-validator;
            includes = [
              ".github/workflows/*.yml"
              ".github/workflows/*.yaml"
              ".github/actions/**/*.yml"
              ".github/actions/**/*.yaml"
            ];
            priority = 1;
          };
          ghalint = {
            command = "${pkgs.writeShellScript "ghalint-check" ''
              set -euo pipefail
              ${pkgs.lib.getExe pkgs.ghalint} run
              ${pkgs.lib.getExe pkgs.ghalint} run-action
            ''}";
            includes = [
              ".github/workflows/*.yml"
              ".github/workflows/*.yaml"
              ".github/actions/**/*.yml"
              ".github/actions/**/*.yaml"
            ];
            priority = 1;
          };
        };
      };
    };
}
