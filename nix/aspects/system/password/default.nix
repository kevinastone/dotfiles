{ config, ... }:
{
  flake.aspects.password = {
    includes = [ config.flake.aspects.sops ];

    nixos =
      { config, lib, ... }:
      let
        user = config.system.primaryUser;
      in
      {
        key = "nix/aspects/system/password/default.nix#nixos";

        config = lib.mkMerge [
          {
            users.mutableUsers = lib.mkDefault false;
          }
          (lib.mkIf (!config.users.mutableUsers) {
            sops.secrets.${user} = {
              sopsFile = ./passwords.sops.yaml;
              neededForUsers = true;
            };

            users.users.${user}.hashedPasswordFile = config.sops.secrets.${user}.path;
          })
        ];
      };
  };
}
