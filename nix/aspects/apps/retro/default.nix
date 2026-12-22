{ config, lib, ... }:
let
  flakeLib = config.flake.lib;
  mkEsDe = import ./_es-de.nix;
  mkManage = import ./_manage.nix;
  mkRetroarch = import ./_retroarch.nix;
  mkSystems = import ./_systems.nix;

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
        (mkManage {
          inherit flakeLib user dataDirectory;
        })
      ];

      nixos =
        { config, pkgs, ... }:
        let
          resolvedUser = if user != null then user else config.system.primaryUser;
          group = config.users.users.${resolvedUser}.group;
          systems = mkSystems pkgs;
          retroarch =
            (mkRetroarch {
              inherit
                lib
                pkgs
                dataDirectory
                systems
                ;
            }).package;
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
          systems = mkSystems pkgs;
          retroarch = mkRetroarch {
            inherit
              lib
              pkgs
              dataDirectory
              systems
              ;
          };
          esDe = mkEsDe {
            inherit
              lib
              pkgs
              dataDirectory
              systems
              ;
          };
        in
        {
          home.file = {
            "ES-DE/controllers/es_controller_mappings.cfg".source = ./es_controller_mappings.cfg;
            "ES-DE/custom_systems/es_systems.xml".source = esDe.systems;
            "ES-DE/gamelists".source = config.lib.file.mkOutOfStoreSymlink "${dataDirectory}/gamelists";
            "ES-DE/settings/es_settings.xml".source = esDe.settings;
          };

          xdg.configFile = {
            "retroarch/config/global.slangp".text = retroarch.globalShader;
            "retroarch/cores".source = "${retroarch.package}/lib/retroarch/cores";
          };
        };
    };
in
{
  flake.aspects.retro = mkRetro { } // {
    provides.for = mkRetro;
  };
}
