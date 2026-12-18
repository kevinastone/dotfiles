{ config, ... }:
{
  flake.aspects.cap.includes = [
    (config.flake.aspects.homebrew._.cask "cap")
  ];
}
