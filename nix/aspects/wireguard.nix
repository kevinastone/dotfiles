{ config, ... }:
{
  flake.aspects.wireguard = {
    includes = [ config.flake.aspects.homebrew ];
    darwin.homebrew.masApps."Wireguard" = 1451685025;
  };
}
