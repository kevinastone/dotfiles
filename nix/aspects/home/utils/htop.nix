{ config, ... }:
{
  flake.aspects.home = {
    includes = [
      (config.flake.aspects.sudo-nopasswd._.executable ({ config, ... }: config.programs.htop.package))
    ];

    homeManager.programs.htop.enable = true;
  };
}
