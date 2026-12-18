{
  flake.aspects.dev.homeManager = {
    programs.antigravity-cli.permissions.allow = [
      # keep-sorted start
      "command(colima)"
      "command(crane)"
      "command(kustomize)"
      "command(regctl)"
      "command(skopeo)"
      # keep-sorted end
    ];
  };
}
