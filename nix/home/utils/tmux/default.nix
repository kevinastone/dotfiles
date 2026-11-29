{ pkgs, self, ... }:
{
  programs.tmux = {
    enable = true;
    extraConfig = builtins.readFile (self + "/tmux.conf");
  };

  home.packages = with pkgs; [
    (writeShellApplication {
      name = "clear-tmux-idle-shells.sh";
      runtimeInputs = [ tmux ];
      text = builtins.readFile ./clear-tmux-idle-shells.sh;
    })
  ];
}
