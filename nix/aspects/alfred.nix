{ config, ... }:
{
  flake.aspects.alfred = {
    includes = [ config.flake.aspects.homebrew ];

    darwin.homebrew.casks = [ "alfred" ];

    homeManager =
      {
        lib,
        config,
        pkgs,
        hostPlatform,
        ...
      }:
      let
        jsonFormat = pkgs.formats.json { };

        # AppKit NSEventModifierFlags bitmask (1 << 17..20)
        modFlags = {
          shift = 131072; # 1 << 17
          ctrl = 262144; # 1 << 18
          opt = 524288; # 1 << 19
          cmd = 1048576; # 1 << 20
        };

        # Carbon HIToolbox/Events.h virtual keycodes
        keyCodes = {
          space = {
            key = 49;
            string = " ";
          };
        };

        disabledHotkey = {
          key = -1;
          mod = -1;
          string = "";
        };

        mkHotkey =
          mods: keyName:
          keyCodes.${keyName}
          // {
            mod = lib.foldl' (acc: m: lib.bitOr acc modFlags.${m}) 0 mods;
          };

        # Shared preferences under <current_prefs>/preferences/<path>
        preferences = {
          "prefs.plist" = {
            location = "United States";
          };
          "features/clipboard/prefs.plist" = {
            hotkey = disabledHotkey;
          };
        };

        # Machine-local preferences under <current_prefs>/preferences/local/<localhash>/<path>
        localPreferences = {
          "hotkey/prefs.plist" = {
            default = mkHotkey [ "ctrl" ] "space";
          };
        };

        alfredSupportDir = "${config.home.homeDirectory}/Library/Application Support/Alfred";
        alfredPrefsJson = "${alfredSupportDir}/prefs.json";

        mkMergeCommands =
          baseDir: attrs:
          lib.concatStringsSep "\n" (
            lib.mapAttrsToList (
              relPath: value:
              let
                safeName = lib.replaceStrings [ "/" "." ] [ "-" "-" ] relPath;
                staticJson = jsonFormat.generate "alfred-pref-${safeName}.json" value;
              in
              ''merge_plist "${baseDir}/${relPath}" ${lib.escapeShellArg staticJson}''
            ) attrs
          );
      in
      {
        targets.darwin.defaults = {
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

        home.activation.alfredPreferencesActivation = lib.mkIf hostPlatform.isDarwin (
          lib.hm.dag.entryAfter [ "linkGeneration" ] ''
            merge_plist() {
              local target_plist="$1"
              local static_json="$2"
              local tmp_plist="''${target_plist}.tmp.$$"
              local existing_json="{}"

              mkdir -p "$(dirname "$target_plist")"

              if [ -f "$target_plist" ]; then
                existing_json="$(/usr/bin/plutil -convert json -o - "$target_plist")"
              fi

              printf '%s\n' "$existing_json" \
                | ${pkgs.jq}/bin/jq -s '.[0] * .[1]' - "$static_json" \
                | /usr/bin/plutil -convert xml1 -o "$tmp_plist" - \
                && mv "$tmp_plist" "$target_plist"
            }

            current_prefs="${alfredSupportDir}/Alfred.alfredpreferences"
            local_hash=""

            if [ -f "${alfredPrefsJson}" ]; then
              parsed_current="$(${pkgs.jq}/bin/jq -r '.current // empty' "${alfredPrefsJson}")"
              if [ -n "$parsed_current" ]; then
                current_prefs="$parsed_current"
              fi
              local_hash="$(${pkgs.jq}/bin/jq -r '.localhash // empty' "${alfredPrefsJson}")"
            fi

            ${mkMergeCommands "$current_prefs/preferences" preferences}

            if [ -n "$local_hash" ]; then
              ${mkMergeCommands "$current_prefs/preferences/local/$local_hash" localPreferences}
            fi
          ''
        );
      };
  };
}
