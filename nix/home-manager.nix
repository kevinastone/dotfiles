{ lib, ... }:
{
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    sharedModules = [
      {
        # Used for backwards compatibility, please read the release notes before changing.
        home.stateVersion = lib.mkDefault "26.11";
      }
    ];
  };
}
