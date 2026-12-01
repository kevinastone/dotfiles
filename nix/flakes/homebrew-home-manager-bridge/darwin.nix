{
  config,
  lib,
  ...
}:
let
  collectList =
    attr:
    lib.flatten (
      lib.mapAttrsToList (
        _user: userConfig: userConfig.homebrew.${attr} or [ ]
      ) config.home-manager.users
    );
  brews = collectList "brews";
  casks = collectList "casks";
  taps = collectList "taps";
  masApps = lib.mergeAttrsList (
    lib.mapAttrsToList (_user: userConfig: userConfig.homebrew.masApps or { }) config.home-manager.users
  );
in
lib.mkIf (config ? home-manager) {
  homebrew = {
    brews = lib.mkIf (brews != [ ]) brews;
    casks = lib.mkIf (casks != [ ]) casks;
    taps = lib.mkIf (taps != [ ]) taps;
    masApps = lib.mkIf (masApps != { }) masApps;
  };
}
