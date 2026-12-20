{ inputs, ... }:
{
  flake-file.inputs.onepassword-shell-plugins = {
    url = "github:1Password/shell-plugins";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  flake.aspects.onepassword.homeManager = {
    key = "nix/aspects/apps/onepassword/default.nix#homeManager";
    imports = [ inputs.onepassword-shell-plugins.hmModules.default ];
    programs._1password-shell-plugins.enable = true;
    # programs._1password-shell-plugins.plugins = with pkgs; [];
  };
}
