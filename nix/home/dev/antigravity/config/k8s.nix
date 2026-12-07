_: {
  programs.antigravity-cli.permissions.allow = [
    # keep-sorted start
    "command(colima)"
    "command(crane)"
    "command(docker info)"
    "command(docker version)"
    "command(kubectl describe)"
    "command(kubectl explain)"
    "command(kubectl get)"
    "command(kubectl kustomize)"
    "command(kubectl logs)"
    "command(kustomize)"
    "command(regctl)"
    "command(skopeo)"
    # keep-sorted end
  ];
}
