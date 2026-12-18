{ config, ... }:
{
  flake.aspects.tailscale = {
    includes = [ (config.flake.aspects.homebrew._.cask "tailscale-app") ];

    homeManager =
      { lib, hostPlatform, ... }:
      lib.mkIf hostPlatform.isDarwin {
        home.shellAliases.tailscale = "/Applications/Tailscale.app/Contents/MacOS/Tailscale";
      };
  };
}
