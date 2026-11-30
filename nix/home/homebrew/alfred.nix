{
  lib,
  config,
  pkgs,
  ...
}:
let
  location = "United States";
  hotkey = {
    key = 49; # Space
    mod = 262144; # Ctrl (NSEventModifierFlagControl)
    string = " ";
  };

  alfredSupportDir = "${config.home.homeDirectory}/Library/Application Support/Alfred";
  alfredPrefsJson = "${alfredSupportDir}/prefs.json";
in
{
  homebrew.casks = [ "alfred" ];

  targets.darwin.defaults = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    "com.runningwithcrayons.Alfred" = {
      skipOnboardingV5 = true;
      skipOnboardingV6 = true;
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

  home.activation = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    alfredPreferencesActivation = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      current_prefs="${alfredSupportDir}/Alfred.alfredpreferences"
      local_hash=""

      if [ -f "${alfredPrefsJson}" ]; then
        parsed_current="$(${pkgs.jq}/bin/jq -r '.current // empty' "${alfredPrefsJson}")"
        if [ -n "$parsed_current" ]; then
          current_prefs="$parsed_current"
        fi
        local_hash="$(${pkgs.jq}/bin/jq -r '.localhash // empty' "${alfredPrefsJson}")"
      fi

      mkdir -p "$current_prefs/preferences"
      /usr/bin/defaults write "$current_prefs/preferences/prefs.plist" location -string ${lib.escapeShellArg location}
      /usr/bin/plutil -convert xml1 "$current_prefs/preferences/prefs.plist"

      if [ -n "$local_hash" ]; then
        hotkey_dir="$current_prefs/preferences/local/$local_hash/hotkey"
        mkdir -p "$hotkey_dir"
        /usr/bin/defaults write "$hotkey_dir/prefs.plist" default -dict \
          key -int ${toString hotkey.key} \
          mod -int ${toString hotkey.mod} \
          string -string ${lib.escapeShellArg hotkey.string}
        /usr/bin/plutil -convert xml1 "$hotkey_dir/prefs.plist"
      fi
    '';
  };
}
