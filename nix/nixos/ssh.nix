{ config, lib, ... }:
let
  keyFiles = lib.fileset.toList (lib.fileset.fileFilter (file: file.hasExt "pub") ../keys);
in
{
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = lib.mkDefault false;
      PermitRootLogin = lib.mkDefault "no";
    };
  };

  users.users.${config.system.primaryUser}.openssh.authorizedKeys.keyFiles = keyFiles;
}
