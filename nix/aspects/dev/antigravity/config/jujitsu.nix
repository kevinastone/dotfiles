{
  flake.aspects.dev.homeManager =
    { config, lib, ... }:
    lib.mkIf config.programs.jujutsu.enable {
      programs.antigravity-cli.permissions.allow = [
        "command(jj status)"
        "command(jj log)"
        "command(jj commit)"
        "command(jj new)"
        "command(jj bookmark)"
        "command(jj abandon)"
        "command(jj squash)"
        "command(jj rebase)"
        "command(jj edit)"
        "command(jj describe)"
        "command(jj diff)"
        "command(jj show)"
        "command(jj restore)"
        "command(jj split)"
        "command(jj resolve)"
        "command(jj config get)"
        "command(jj config list)"
        "command(jj op log)"
      ];

      home.file.".gemini/config/rules/jujutsu.md".text = ''
        # Version Control

        - Before running version control commands, check whether the repository root contains a `.jj` directory.
        - When `.jj` is present (including colocated `.jj` + `.git` repositories), use `jj` instead of `git` for VCS operations (`jj status`, `jj diff`, `jj log`, `jj commit -m ...`, `jj describe`, `jj new`, etc.).
        - Do not use `git add` or `git commit` in a Jujutsu repository.
      '';
    };
}
