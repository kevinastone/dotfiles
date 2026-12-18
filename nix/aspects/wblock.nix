{ config, ... }:
{
  flake.aspects.wblock = {
    includes = [ config.flake.aspects.homebrew ];
    darwin.homebrew.masApps."wBlock" = 6746388723;
  };
}
