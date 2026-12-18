{ config, ... }:
{
  flake.aspects.media = {
    includes = [
      (config.flake.aspects.homebrew._.casks [
        # keep-sorted start
        "handbrake-app"
        "quicklook-video"
        # keep-sorted end
      ])
    ];

    homeManager =
      { pkgs, ... }:
      {
        home.packages = [ pkgs.rename ];
      };
  };
}
