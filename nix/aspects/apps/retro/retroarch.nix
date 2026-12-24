{ config, lib, ... }:
let
  flakeLib = config.flake.lib;
  mkSystems = import ./_systems.nix;
  mkShaderDir = pkgs: "${pkgs.libretro-shaders-slang}/share/libretro/shaders/shaders_slang";

  mkRetroarch =
    {
      user ? null,
      dataDirectory ? "/opt/retro",
    }:
    let
      mkPackage =
        pkgs:
        let
          systems = mkSystems pkgs;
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
          cores = lib.unique (lib.concatMap (sys: map (core: core.pkg) sys.cores) systems);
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
            savefile_directory = "${dataDirectory}/saves";
            savestate_directory = "${dataDirectory}/states";
            sort_savefiles_enable = "true";
            sort_savestates_enable = "true";
            system_directory = "${dataDirectory}/bios";
            video_driver = "vulkan";
            video_fullscreen = "true";
            video_shader_dir = mkShaderDir pkgs;
            video_shader_enable = "true";
            video_vsync = "true";
          };
        };
    in
    {
      nixos =
        { config, pkgs, ... }:
        let
          retroarch = mkPackage pkgs;
          mameIni = pkgs.writeText "mame.ini" ''
            skip_gameinfo 1
          '';
        in
        {
          key = "nix/aspects/apps/retro/retroarch.nix#nixos";

          programs.gamemode.enable = true;

          environment.systemPackages = [ retroarch ];

          systemd.services."cage-tty1".path = [ retroarch ];

          systemd.tmpfiles.rules =
            flakeLib.mkUserDirs config user [
              "${dataDirectory}/bios"
              "${dataDirectory}/bios/mame"
              "${dataDirectory}/bios/mame/ini"
              "${dataDirectory}/saves"
              "${dataDirectory}/states"
            ]
            ++ [
              "L+ ${dataDirectory}/bios/mame/ini/mame.ini - - - - ${mameIni}"
            ];
        };

      homeManager =
        { pkgs, ... }:
        let
          retroarch = mkPackage pkgs;
        in
        {
          xdg.configFile = {
            "retroarch/config/MAME/MAME.opt".text = ''
              mame_read_config = "enabled"
            '';
            "retroarch/config/global.slangp".text = ''
              #reference "${mkShaderDir pkgs}/crt/zfast-crt.slangp"
            '';
            "retroarch/cores".source = "${retroarch}/lib/retroarch/cores";
          };
        };
    };
in
{
  flake.aspects.retro.provides.retroarch = mkRetroarch { } // {
    provides.for = mkRetroarch;
  };
}
