{ config, ... }:
{
  flake.aspects.home = {
    includes = [ config.flake.aspects.sudo-nopasswd ];

    homeManager =
      { pkgs, ... }:
      {
        programs.htop.enable = true;

        sudo.nopasswd.executables = [ pkgs.htop ];
      };
  };
}
