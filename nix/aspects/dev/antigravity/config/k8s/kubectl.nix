{
  flake.aspects.dev.homeManager = {
    programs.antigravity-cli.permissions.allow = [
      # keep-sorted start
      "command(kubectl describe)"
      "command(kubectl explain)"
      "command(kubectl get)"
      "command(kubectl kustomize)"
      "command(kubectl logs)"
      # keep-sorted end
    ];
  };
}
