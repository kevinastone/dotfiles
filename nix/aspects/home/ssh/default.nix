{
  flake.aspects.home.homeManager = {
    programs.ssh = {
      enable = true;
      enableDefaultConfig = false;
    };
  };
}
