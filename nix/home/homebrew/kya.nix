{
  homebrew.casks = [
    "keepingyouawake"
  ];

  targets.darwin.defaults = {
    "info.marcel-dierkes.KeepingYouAwake" = {
      "info.marcel-dierkes.KeepingYouAwake.ActivateOnLaunch" = true;
    };
  };
}
