{ lib, ... }:
let
  inherit (import ../../_lib.nix { inherit lib; }) writeNuBin;
in
{
  flake.aspects.media.homeManager =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        (writeNuBin pkgs {
          script = ./title-rename.nu;
          runtimeInputs = [ ffmpeg ];
        })
        (writeNuBin pkgs {
          script = ./prefix-rename.nu;
        })
        (writeNuBin pkgs {
          script = ./unnest-video-file.nu;
          runtimeInputs = [ gum ];
        })
        (writeShellApplication {
          name = "spherical-sbs-metadata.sh";
          runtimeInputs = [ exiftool ];
          text = builtins.readFile ./spherical-sbs-metadata.sh;
        })
      ];
    };
}
