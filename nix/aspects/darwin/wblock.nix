{ config, ... }:
{
  flake.aspects.wblock.includes = [
    (config.flake.aspects.homebrew._.mas { "wBlock" = 6746388723; })
  ];
}
