{
  lib,
  pkgs,
  ...
}:
{
  homebrew.casks = [
    "keepingyouawake"
  ];

  targets.darwin.defaults = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    "info.marcel-dierkes.KeepingYouAwake" = {
      "info.marcel-dierkes.KeepingYouAwake.ActivateOnLaunch" = true;
    };
  };
}
