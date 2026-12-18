{
  flake.aspects.admin.homeManager =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        # keep-sorted start
        arping
        iperf
        iperf3
        siege
        virt-viewer # alternative vnc-viewer (remote-viewer)
        # keep-sorted end
      ];
    };
}
