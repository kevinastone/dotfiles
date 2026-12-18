{ inputs, ... }:
{
  flake.aspects.home.homeManager = {
    programs.git = {
      enable = true;
      ignores = [ ".DS_Store" ];
      # Keep bulk git config external for better re-use
      includes = [
        { path = inputs.self + "/config/git/config"; }
      ];
    };
    programs.lazygit.enable = true;
  };
}
