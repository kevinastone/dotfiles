{
  flake.aspects.dev.homeManager =
    { pkgs, ... }:
    {
      home.packages = [ pkgs.gh ];

      programs.antigravity-cli.permissions.allow = [
        # keep-sorted start
        "command(regex:^gh (pr|issue|repo|run|release) (view|list|status|diff|checks)(\\s+.*)?$)"
        "command(regex:^gh search (code|commits|issues|prs|repos)(\\s+.*)?$)"
        "read_url(https://github.com)"
        "read_url(https://raw.githubusercontent.com)"
        ''command(regex:^curl\b.*https://api\.github\.com/)''
        ''command(regex:^curl\b.*https://raw\.githubusercontent\.com/)''
        # keep-sorted end
      ];
    };
}
