{
  flakeLib,
  user ? null,
  dataDirectory ? "/opt/retro",
}:
{
  nixos =
    { config, pkgs, ... }:
    let
      resolvedUser = if user != null then user else config.system.primaryUser;
      group = config.users.users.${resolvedUser}.group;
      retroManage = flakeLib.writeNuBin pkgs {
        script = ./retro-manage.nu;
        runtimeInputs = [
          pkgs.coreutils
          pkgs.igir
          pkgs.mame-tools
          pkgs.skyscraper
        ];
        env.RETRO_DATA_DIR = dataDirectory;
      };
    in
    {
      key = "nix/aspects/apps/retro/_manage.nix#nixos";

      environment.systemPackages = [
        pkgs.igir
        pkgs.mame-tools
        pkgs.skyscraper
        retroManage
      ];

      systemd.tmpfiles.rules = [
        "d ${dataDirectory}/dats 0775 ${resolvedUser} ${group} -"
      ];
    };
}
