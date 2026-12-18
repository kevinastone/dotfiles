{
  flake.aspects.zed.homeManager = {
    programs.zed-editor = {
      enable = true;
      mutableUserKeymaps = false;
      mutableUserSettings = false;
    };
  };
}
