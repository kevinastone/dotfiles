{
  flake.aspects.dev.homeManager =
    { config, ... }:
    {
      programs.mise = {
        enable = true;
        enableFishIntegration = true;

        globalConfig.settings = {
          # Don't activate mise unless there's a local .mise.toml
          idiomatic_version_file_enable_tools = [ ];
          ceiling_paths = [ config.home.homeDirectory ];
          verbose = false;
          # Workaround for mise bug not able to use TLS 1.3 (fixed in mise 2026.12.2)
          # https://github.com/NixOS/nixpkgs/pull/597104
          aqua.github_attestations = false;
        };
      };
    };
}
