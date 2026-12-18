{ config, ... }:
{
  imports = [
    # keep-sorted start
    ./fish.nix
    ./smb
    ./system
    # keep-sorted end
  ];

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 6;

  nix.settings.trusted-users = [
    "root"
    "@admin"
  ];

  nix.gc.interval = {
    Weekday = 0;
    Hour = 0;
    Minute = 0;
  };

  # Add ability to used TouchID for sudo authentication
  security.pam.services.sudo_local.touchIdAuth = true;
  security.pam.services.sudo_local.reattach = true;

  # Declare the user that will be running `nix-darwin`.
  users.users.${config.system.primaryUser} = {
    name = config.system.primaryUser;
    home = "/Users/${config.system.primaryUser}";
  };
}
