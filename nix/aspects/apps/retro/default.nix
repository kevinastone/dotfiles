{ config, ... }:
let
  mkRetroarch =
    pkgs: romDirectory:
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
      cores = pkgs.retroarch-full.cores;
      settings = {
        audio_driver = "pulse";
        config_save_on_exit = "false";
        fps_show = "false";
        gamemode_enable = "true";
        input_driver = "udev";
        input_menu_toggle_gamepad_combo = "9";
        input_quit_gamepad_combo = "0";
        joypad_autoconfig_dir = "${joypadAutoconfig}";
        menu_driver = "ozone";
        savefile_directory = "${romDirectory}/saves";
        savestate_directory = "${romDirectory}/states";
        sort_savefiles_enable = "true";
        sort_savestates_enable = "true";
        video_driver = "vulkan";
        video_fullscreen = "true";
        video_shader_dir = "${pkgs.libretro-shaders-slang}/share/libretro/shaders/shaders_slang";
        video_shader_enable = "true";
        video_vsync = "true";
      };
    };

  mkRetro =
    {
      user ? null,
      romDirectory ? "/opt/roms",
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
          retroarch = mkRetroarch pkgs romDirectory;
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
            "d ${romDirectory} 0775 ${resolvedUser} ${group} -"
            "d ${romDirectory}/saves 0775 ${resolvedUser} ${group} -"
            "d ${romDirectory}/states 0775 ${resolvedUser} ${group} -"
          ];
        };

      homeManager =
        { pkgs, ... }:
        let
          retroarch = mkRetroarch pkgs romDirectory;
          esSettings = pkgs.writeText "es_settings.xml" (
            builtins.replaceStrings [ ''value="/opt/roms"'' ] [ ''value="${romDirectory}"'' ] (
              builtins.readFile ./es_settings.xml
            )
          );
        in
        {
          home.file = {
            "ES-DE/controllers/es_controller_mappings.cfg".source = ./es_controller_mappings.cfg;
            "ES-DE/custom_systems/es_systems.xml".source = ./es_systems.xml;
            "ES-DE/settings/es_settings.xml".source = esSettings;
          };

          xdg.configFile."retroarch/cores".source = "${retroarch}/lib/retroarch/cores";
        };
    };
in
{
  flake.aspects.retro = mkRetro { } // {
    provides.for = mkRetro;
  };
}
