{ config, ... }:
{
  flake.aspects.dev = {
    includes = [
      config.flake.aspects.homebrew
      config.flake.aspects.nixvim
    ];

    darwin.homebrew.casks = [
      # keep-sorted start
      "etcher"
      "raspberry-pi-imager"
      # keep-sorted end
    ];

    homeManager =
      {
        lib,
        pkgs,
        hostPlatform,
        ...
      }:
      {
        home.packages = [
          pkgs.duckdb
        ]
        ++ lib.optionals hostPlatform.isDarwin [
          pkgs.cyberduck
        ];
      };
  };
}
