{
  imports = [
    ./keymap.nix
    ./languages.nix
    ./settings.nix
  ];
  programs.zed-editor = {
    enable = true;
    mutableUserKeymaps = false;
    mutableUserSettings = false;
  };
}
