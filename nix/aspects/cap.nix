{ config, ... }:
{
  flake.aspects.cap = {
    includes = [ config.flake.aspects.homebrew ];
    darwin.homebrew.casks = [ "cap" ];
  };
}
