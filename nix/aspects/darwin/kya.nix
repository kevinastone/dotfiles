{ config, ... }:
{
  flake.aspects.kya = {
    includes = [ (config.flake.aspects.homebrew._.cask "keepingyouawake") ];

    homeManager.targets.darwin.defaults."info.marcel-dierkes.KeepingYouAwake" = {
      "info.marcel-dierkes.KeepingYouAwake.ActivateOnLaunch" = true;
    };
  };
}
