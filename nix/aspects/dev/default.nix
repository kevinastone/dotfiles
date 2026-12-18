{ config, ... }:
{
  flake.aspects.dev = {
    includes = [
      (config.flake.aspects.homebrew._.casks [
        # keep-sorted start
        "etcher"
        "raspberry-pi-imager"
        # keep-sorted end
      ])
      config.flake.aspects.nixvim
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
