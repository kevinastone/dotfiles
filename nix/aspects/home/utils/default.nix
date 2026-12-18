{
  flake.aspects.home.homeManager =
    { pkgs, ... }:
    {
      home.packages = with pkgs; [
        # keep-sorted start
        dua # disk-usage analyzer
        duckdb
        fpart
        httpie
        iperf
        iperf3
        moreutils
        mosh
        ripgrep
        # keep-sorted end
      ];

      # keep-sorted start
      programs.bat.enable = true;
      programs.broot.enable = true;
      programs.btop.enable = true;
      programs.jq.enable = true;
      # keep-sorted end
    };
}
