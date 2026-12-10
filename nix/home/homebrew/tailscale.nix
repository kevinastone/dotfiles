{ pkgs, lib, ... }: {
  config = lib.mkIf pkgs.stdenv.hostPlatform.isDarwin {
    homebrew.casks = [ "tailscale-app" ];

    home.shellAliases = {
      tailscale = "/Applications/Tailscale.app/Contents/MacOS/Tailscale";
    };
  };
}
