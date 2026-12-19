{ lib, ... }:
{
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = lib.mkDefault false;
      PermitRootLogin = lib.mkDefault "no";
    };
  };

  users.users.kstone.openssh.authorizedKeys.keyFiles = [
    ../keys/kstone.pub
  ];
}
