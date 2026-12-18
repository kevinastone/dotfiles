{
  flake.aspects.dev.homeManager = {
    programs.antigravity-cli.permissions.allow = [
      # keep-sorted start
      "command(nix)"
      "read_file(/nix/store)"
      # keep-sorted end
    ];
  };
}
