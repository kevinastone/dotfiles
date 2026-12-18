{
  flake.aspects.chrome.homeManager =
    {
      lib,
      pkgs,
      hostPlatform,
      ...
    }:
    {
      programs.chromium = {
        enable = true;
        package = pkgs.google-chrome;
      };

      home.file."Library/Services" = lib.mkIf hostPlatform.isDarwin {
        source = ./services;
        recursive = true;
      };
    };
}
