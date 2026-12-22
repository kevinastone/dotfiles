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
        virt-viewer # alternative vnc-viewer (remote-viewer)
        # keep-sorted end
      ];
    };
}
