{
  flake.aspects.dev.homeManager = {
    programs.antigravity-cli.permissions.allow = [
      # keep-sorted start
      "command(helm show)"
      "command(helm template)"
      # keep-sorted end
    ];
  };
}
