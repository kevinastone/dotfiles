{
  flake.aspects.zed.homeManager = {
    programs.zed-editor.extensions = [
      # keep-sorted start
      "cue"
      "git-firefly"
      "html"
      "sql"
      "toml"
      # keep-sorted end
    ];
  };
}
