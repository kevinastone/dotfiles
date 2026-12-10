{
  config,
  nix-homebrew,
  username,
  homebrew-core,
  homebrew-cask,
  ...
}:
{
  imports = [
    nix-homebrew.darwinModules.nix-homebrew
    {
      nix-homebrew = {
        # Install Homebrew under the default prefix
        enable = true;
        # User owning the Homebrew prefix
        user = username;
        taps = {
          "homebrew/homebrew-core" = homebrew-core;
          "homebrew/homebrew-cask" = homebrew-cask;
        };
        mutableTaps = false;
        autoMigrate = true;
      };
    }
  ];

  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = false;
      cleanup = "zap";
      upgrade = true;
    };
    taps = map (name: {
      inherit name;
      trusted = true;
    }) (builtins.attrNames config.nix-homebrew.taps);
    brews = [ "mas" ];

    masApps = {
      "Wireguard" = 1451685025;
      "wBlock" = 6746388723;
    };
  };
}
