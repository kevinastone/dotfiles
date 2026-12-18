{
  flake.aspects.home.homeManager =
    { lib, ... }:
    {
      programs.jujutsu = {
        enable = true;
        settings = {
          user = {
            email = "kevinastone@gmail.com";
            name = "Kevin Stone";
          };
          templates.log = "builtin_log_comfortable";
          revsets = {
            log = "present(@) | ancestors(trunk()..@, 2) | trunk()";
            bookmark-advance-to = "heads(::@ & ~empty())";
          };
          aliases = {
            pull = [
              "util"
              "exec"
              "--"
              "sh"
              "-c"
              "jj git fetch \"$@\" && jj rebase -o 'trunk()'"
              ""
            ];
            push = [
              "util"
              "exec"
              "--"
              "sh"
              "-c"
              "jj tug && jj git push \"$@\""
              ""
            ];
            tug = [
              "bookmark"
              "advance"
            ];
            drop = [
              "abandon"
              "--retain-bookmarks"
            ];
            fixup = [
              "squash"
              "--use-destination-message"
            ];
            history = [
              "log"
              "-r"
              "::@"
              "-T"
              "builtin_log_detailed"
            ];
            hist = [ "history" ];
          };
          ui = {
            default-command = "log";
            diff-editor = lib.mkDefault ":builtin";
          };
        };
      };

      programs.jjui.enable = true;
    };
}
