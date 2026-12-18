{ inputs, ... }:
{
  flake.aspects.home.homeManager =
    { pkgs, ... }:
    {
      programs.tmux = {
        enable = true;
        extraConfig = builtins.readFile (inputs.self + "/tmux.conf");
      };

      home.packages = with pkgs; [
        (writeShellApplication {
          name = "clear-tmux-idle-shells.sh";
          runtimeInputs = [ tmux ];
          text = builtins.readFile ./clear-tmux-idle-shells.sh;
        })
      ];
    };
}
