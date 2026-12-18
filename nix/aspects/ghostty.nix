{
  flake.aspects.ghostty.homeManager =
    { pkgs, hostPlatform, ... }:
    let
      ghosttyPkg = with pkgs; if hostPlatform.isDarwin then ghostty-bin else ghostty;
    in
    {
      programs.ghostty = {
        enable = true;
        package = ghosttyPkg;
        settings = {
          auto-update = "off";
          confirm-close-surface = false;
          window-inherit-working-directory = false;
          tab-inherit-working-directory = false;
          split-inherit-working-directory = false;
          shell-integration-features = "ssh-env";
          bell-features = "no-attention, no-title";
        };
      };
    };
}
