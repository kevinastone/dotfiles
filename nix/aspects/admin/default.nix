{ config, ... }:
let
  inherit (config.flake.lib) writeNuBin;
in
{
  flake.aspects.admin.homeManager =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        # keep-sorted start
        arping
        iperf2
        iperf3
        siege
        # keep-sorted end
        (writeNuBin pkgs {
          script = ./vnc-view.nu;
          runtimeInputs = [ python3Packages.websockify ];
          env.NOVNC_WEB = "${novnc}/share/webapps/novnc";
        })
      ];
    };
}
