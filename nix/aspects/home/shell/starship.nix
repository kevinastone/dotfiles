{ inputs, ... }:
{
  flake.aspects.home.homeManager =
    { lib, ... }:
    {
      programs.starship = {
        enable = true;
        enableBashIntegration = true;
        enableFishIntegration = true;
        enableZshIntegration = true;
        settings = lib.importTOML (inputs.self + "/config/starship.toml");
      };
    };
}
