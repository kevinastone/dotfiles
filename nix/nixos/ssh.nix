{
  config,
  lib,
  sshKeyFiles,
  ...
}:
{
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = lib.mkDefault false;
      PermitRootLogin = lib.mkDefault "no";
    };
  };

  users.users.${config.system.primaryUser}.openssh.authorizedKeys.keyFiles = sshKeyFiles;
}
