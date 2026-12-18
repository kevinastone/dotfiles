{
  flake.aspects.dev.homeManager = {
    programs.antigravity-cli = {
      enable = true;
      mutableSettings = true;
    };
  };
}
