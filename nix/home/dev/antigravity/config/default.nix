_: {
  imports = [
    # keep-sorted start
    ./git.nix
    ./jujitsu.nix
    ./k8s.nix
    ./nix.nix
    ./pnpm.nix
    ./rust.nix
    # keep-sorted end
  ];

  programs.antigravity-cli.permissions.allow = [
    "command(cat)"
    "command(echo)"
    "command(head)"
    "command(tail)"
    "command(ls)"
    "command(find)"
    "command(grep)"
    "command(which)"
    "command(file)"
    "command(jq)"
    "command(ps)"
    "command(uname)"
    "command(cue)"
    "command(mkdir)"
    "command(wc)"
    "command(date)"
    "command(sort)"
    "command(tr)"
    "command(sed)"
    "command(rg)"
  ];
}
