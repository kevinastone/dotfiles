{
  flake.aspects.onepassword.homeManager =
    {
      lib,
      pkgs,
      hostPlatform,
      ...
    }:
    lib.mkIf hostPlatform.isLinux {
      # Only linux can be installed via nixpkgs
      home.packages = [
        pkgs._1password-gui
        pkgs._1password-cli
      ];
    };
}
