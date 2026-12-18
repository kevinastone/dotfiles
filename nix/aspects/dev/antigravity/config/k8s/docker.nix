{
  flake.aspects.dev.homeManager = {
    programs.antigravity-cli.permissions.allow = [
      # keep-sorted start
      "command(docker info)"
      "command(docker version)"
      # keep-sorted end
    ];
  };
}
