{
  flake.aspects.dev.homeManager = {
    programs.antigravity-cli.permissions.allow = [
      # keep-sorted start
      "command(pnpm check)"
      "command(pnpm check:types)"
      "command(pnpm format)"
      "command(pnpm test)"
      # keep-sorted end
    ];
  };
}
