{
  flake.aspects.home.homeManager = {
    programs.fish.enable = true;

    # Disable conf.d as it's specialized against nix solutions
    xdg.configFile."fish/conf.d" = {
      source = ./conf.d;
      recursive = true;
    };
  };
}
