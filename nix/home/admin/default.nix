{ pkgs, ... }:
{
  home.packages = with pkgs; [
    arping
    siege
    # alternative vnc-viewer (remote-viewer)
    virt-viewer
  ];
}
