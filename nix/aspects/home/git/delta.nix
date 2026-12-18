{
  flake.aspects.home.homeManager = {
    programs.delta = {
      enable = true;
      enableGitIntegration = true;
      enableJujutsuIntegration = true;
      options = {
        navigate = true;
        tabs = 4;
      };
    };
  };
}
