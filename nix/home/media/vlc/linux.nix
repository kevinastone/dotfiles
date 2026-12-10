{ pkgs, ... }:
{
  home.packages = [ pkgs.vlc ];

  xdg.configFile."vlc/vlcrc".source = ./vlcrc;
}
