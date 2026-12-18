{ lib, ... }:
let
  # Extracted from https://github.com/microsoft/vscode-sublime-keybindings/blob/main/package.json
  sublimeKeybindings = lib.importJSON ./sublime-keybindings.json;
in
[
  {
    command = "workbench.action.openRecent";
    key = "ctrl+alt+p";
    mac = "ctrl+cmd+p";
  }
]
++ sublimeKeybindings
