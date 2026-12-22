{ config, lib, ... }:
let
  mkEsSettings =
    pkgs: settings:
    let
      renderEntry =
        name: value:
        if builtins.isBool value then
          ''<bool name="${name}" value="${lib.boolToString value}" />''
        else if builtins.isInt value then
          ''<int name="${name}" value="${toString value}" />''
        else
          ''<string name="${name}" value="${lib.escapeXML value}" />'';
    in
    pkgs.writeText "es_settings.xml" (
      ''
        <?xml version="1.0"?>
      ''
      + lib.concatStringsSep "\n" (lib.mapAttrsToList renderEntry settings)
      + "\n"
    );

  mkEsSystems =
    pkgs: systems:
    (pkgs.formats.xml { }).generate "es_systems.xml" {
      systemList.system = map (sys: {
        inherit (sys)
          name
          fullname
          path
          platform
          theme
          ;
        extension = lib.concatStringsSep " " sys.extensions;
        command = map (cmd: {
          "@label" = cmd.label;
          "#text" =
            if cmd ? core then
              "%EMULATOR_RETROARCH% -L %CORE_RETROARCH%/${cmd.core}_libretro.so %ROM%"
            else
              cmd.command;
        }) sys.commands;
      }) systems;
    };

  mkRetroarch =
    pkgs: dataDirectory:
    let
      joypadAutoconfig = pkgs.runCommand "retroarch-joypad-autoconfig-custom" { } ''
        cp -r ${pkgs.retroarch-joypad-autoconfig}/share/libretro/autoconfig $out
        chmod -R u+w $out

        # Remove conflicting DragonRise duplicate profiles
        rm -f \
          "$out/udev/DragonRise_N64.cfg" \
          "$out/sdl2/DragonRise Inc. Generic USB Joystick.cfg" \
          "$out/hid/DragonRise_ZeroDelay.cfg" \
          "$out/dinput/DragonRise_Inc.___Generic___USB__Joystick__.cfg" \
          "$out/udev/DragonRise Inc. NES.cfg" \
          "$out/android/DragonRise.cfg" \
          "$out/udev/DragonRise_Inc._PC_TWIN_SHOCK_Gamepad.cfg" \
          "$out/udev/DragonRise_Inc.___Generic___USB__Joystick__.cfg" \
          "$out/udev/DragonRise_X-Box_Gamepad_with_Force_Feedback.cfg" \
          "$out/udev/DragonRise Inc. Gamepad.cfg" \
          "$out/udev/DIALOG_GP-A11.cfg" \
          "$out/dinput/Retrolink_N64_USB.cfg" \
          "$out/dinput/Defender Joystick Cobra R4.cfg" \
          "$out/dinput/SQONYY_gamepad.cfg" \
          "$out/udev/Generic   USB  Joystick  .cfg" \
          "$out/udev/Retrolink_N64_USB_controller.cfg" \
          "$out/udev/Microntek              USB Joystick          .cfg" \
          "$out/hid/Retrolink_N64_USB_Controller.cfg"

        install -Dm444 ${./dragon_rise.cfg} "$out/udev/dragon_rise.cfg"
      '';
    in
    pkgs.retroarch-bare.wrapper {
      cores = with pkgs.libretro; [
        # keep-sorted start
        beetle-lynx
        beetle-ngp
        beetle-pce-fast
        beetle-psx-hw
        beetle-saturn
        bsnes
        fbneo
        fceumm
        flycast
        gambatte
        genesis-plus-gx
        mame
        mame2003-plus
        melonds
        mesen
        mgba
        mupen64plus
        picodrive
        ppsspp
        prosystem
        sameboy
        snes9x
        stella
        swanstation
        # keep-sorted end
      ];
      settings = {
        audio_driver = "pipewire";
        config_save_on_exit = "false";
        fps_show = "false";
        gamemode_enable = "true";
        input_driver = "udev";
        input_menu_toggle_gamepad_combo = "9";
        input_quit_gamepad_combo = "0";
        joypad_autoconfig_dir = "${joypadAutoconfig}";
        menu_driver = "ozone";
        preemptive_frames_enable = "true";
        run_ahead_frames = "1";
        savefile_directory = "${dataDirectory}/saves";
        savestate_directory = "${dataDirectory}/states";
        sort_savefiles_enable = "true";
        sort_savestates_enable = "true";
        system_directory = "${dataDirectory}/bios";
        video_driver = "vulkan";
        video_frame_delay_auto = "true";
        video_fullscreen = "true";
        video_hard_sync = "true";
        video_shader_dir = "${pkgs.libretro-shaders-slang}/share/libretro/shaders/shaders_slang";
        video_shader_enable = "true";
        video_vsync = "true";
      };
    };

  mkRetro =
    {
      user ? null,
      dataDirectory ? "/opt/retro",
    }:
    {
      includes = [
        config.flake.aspects.bluetooth
        config.flake.aspects.home
        config.flake.aspects.pipewire
        (config.flake.aspects.cage._.run {
          inherit user;
          program = pkgs: "${pkgs.es-de}/bin/es-de";
          environment.SDL_VIDEODRIVER = "wayland";
        })
      ];

      nixos =
        { config, pkgs, ... }:
        let
          resolvedUser = if user != null then user else config.system.primaryUser;
          group = config.users.users.${resolvedUser}.group;
          retroarch = mkRetroarch pkgs dataDirectory;
        in
        {
          key = "nix/aspects/apps/retro/default.nix#for";

          programs.gamemode.enable = true;

          environment.systemPackages = [
            pkgs.es-de
            pkgs.linuxConsoleTools
            retroarch
          ];

          systemd.services."cage-tty1".path = [ retroarch ];

          systemd.tmpfiles.rules = [
            "d ${dataDirectory} 0775 ${resolvedUser} ${group} -"
            "d ${dataDirectory}/bios 0775 ${resolvedUser} ${group} -"
            "d ${dataDirectory}/gamelists 0775 ${resolvedUser} ${group} -"
            "d ${dataDirectory}/media 0775 ${resolvedUser} ${group} -"
            "d ${dataDirectory}/roms 0775 ${resolvedUser} ${group} -"
            "d ${dataDirectory}/saves 0775 ${resolvedUser} ${group} -"
            "d ${dataDirectory}/states 0775 ${resolvedUser} ${group} -"
          ];
        };

      homeManager =
        { config, pkgs, ... }:
        let
          retroarch = mkRetroarch pkgs dataDirectory;

          esSettings = mkEsSettings pkgs {
            # keep-sorted start
            ApplicationUpdaterFrequency = "never";
            CollectionSystemsAuto = "favorites,recent";
            CreatePlaceholderSystemDirectories = false;
            MediaDirectory = "${dataDirectory}/media";
            MediaViewerVideoAudio = false;
            ROMDirectory = "${dataDirectory}/roms";
            ScreensaverVideoAudio = false;
            ShowHiddenFiles = true;
            ShowHiddenGames = true;
            Theme = "linear-es-de";
            ThemeVariant = "textlistWithVideos";
            ViewsVideoAudio = false;
            # keep-sorted end
          };

          esSystems = mkEsSystems pkgs [
            {
              name = "arcade";
              fullname = "Arcade";
              path = "%ROMPATH%/arcade";
              extensions = [
                ".acgame"
                ".arcadedef"
                ".cmd"
                ".CMD"
                ".desktop"
                ".gam"
                ".GAM"
                ".lindbergh"
                ".neo"
                ".NEO"
                ".sh"
                ".7z"
                ".7Z"
                ".zip"
                ".ZIP"
              ];
              commands = [
                {
                  label = "MAME 2003-Plus";
                  core = "mame2003_plus";
                }
                {
                  label = "FinalBurn Neo";
                  core = "fbneo";
                }
                {
                  label = "MAME 2016";
                  core = "mame2016";
                }
                {
                  label = "MAME - Current";
                  core = "mame";
                }
                {
                  label = "MAME 2010";
                  core = "mame2010";
                }
                {
                  label = "FB Alpha 2012";
                  core = "fbalpha2012";
                }
              ];
              platform = "arcade";
              theme = "arcade";
            }
          ];
        in
        {
          home.file = {
            "ES-DE/controllers/es_controller_mappings.cfg".source = ./es_controller_mappings.cfg;
            "ES-DE/custom_systems/es_systems.xml".source = esSystems;
            "ES-DE/gamelists".source = config.lib.file.mkOutOfStoreSymlink "${dataDirectory}/gamelists";
            "ES-DE/settings/es_settings.xml".source = esSettings;
          };

          xdg.configFile = {
            "retroarch/config/global.slangp".text = ''
              #reference "${pkgs.libretro-shaders-slang}/share/libretro/shaders/shaders_slang/crt/crt-lottes.slangp"
            '';
            "retroarch/cores".source = "${retroarch}/lib/retroarch/cores";
          };
        };
    };
in
{
  flake.aspects.retro = mkRetro { } // {
    provides.for = mkRetro;
  };
}
