{ config, ... }:
{
  flake.aspects.wireguard.includes = [
    (config.flake.aspects.homebrew._.mas { "Wireguard" = 1451685025; })
  ];
}
