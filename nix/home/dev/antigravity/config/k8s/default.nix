_: {
  imports = [
    # keep-sorted start
    ./docker.nix
    ./helm.nix
    ./kubectl.nix
    # keep-sorted end
  ];
  programs.antigravity-cli.permissions.allow = [
    # keep-sorted start
    "command(colima)"
    "command(crane)"
    "command(kustomize)"
    "command(regctl)"
    "command(skopeo)"
    # keep-sorted end
  ];
}
