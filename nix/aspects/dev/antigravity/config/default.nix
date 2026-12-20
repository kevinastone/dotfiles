{
  flake.aspects.dev.homeManager = {
    programs.antigravity-cli.permissions.allow = [
      # keep-sorted start
      "command(awk)"
      "command(cat)"
      "command(cue)"
      "command(date)"
      "command(echo)"
      "command(file)"
      "command(find)"
      "command(grep)"
      "command(head)"
      "command(jq)"
      "command(ls)"
      "command(mkdir)"
      "command(ps)"
      "command(rg)"
      "command(sed)"
      "command(sort)"
      "command(tail)"
      "command(tr)"
      "command(uname)"
      "command(wc)"
      "command(which)"
      # keep-sorted end
    ];
  };
}
