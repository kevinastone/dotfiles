{ pkgs, ... }:
let
  pythonPkg = pkgs.python314;
in
{
  imports = [
    # keep-sorted start
    ./vim.nix
    ./zed.nix
    # keep-sorted end
  ];

  home.packages = with pkgs; [
    (pythonPkg.withPackages (
      python-pkgs: with python-pkgs; [
        # keep-sorted start
        numpy
        pandas
        # keep-sorted end
      ]
    ))
    uv
  ];
}
