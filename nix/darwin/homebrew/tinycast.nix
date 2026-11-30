{
  homebrew.casks = [ "tinycast" ];

  system.defaults.CustomUserPreferences = {
    "com.abueammar.tinycast" = {
      compactMode = true;
      appleShortcutsEnabled = true;
      extensionsEnabled = true;

      "hotkey.togglePalette" = builtins.toJSON {
        combo._0 = {
          carbonModifiers = 4096; # Ctrl
          carbonKeyCode = 49; # Space
        };
      };
    };
    "com.apple.symbolichotkeys" = {
      AppleSymbolicHotKeys = {
        # Disable Ctrl + Space (Select the previous input source)
        "60" = {
          enabled = false;
        };
      };
    };
  };
}
