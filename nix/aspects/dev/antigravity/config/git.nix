{
  flake.aspects.dev.homeManager =
    { lib, config, ... }:
    {
      programs.antigravity-cli.permissions.allow = lib.optionals config.programs.git.enable [
        # keep-sorted start
        "command(git add)"
        "command(git branch)"
        "command(git commit)"
        "command(git diff)"
        "command(git grep)"
        "command(git log)"
        "command(git ls-files)"
        "command(git ls-remote)"
        "command(git show)"
        "command(git status)"
        # keep-sorted end
      ];
    };
}
