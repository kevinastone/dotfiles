{
  lib,
  hostPlatform,
  onepassword-shell-plugins,
  ...
}:
{
  imports = [
    onepassword-shell-plugins.hmModules.default
  ]
  ++ lib.optionals hostPlatform.isDarwin [ ./darwin.nix ]
  ++ lib.optionals hostPlatform.isLinux [ ./linux.nix ];

  programs._1password-shell-plugins.enable = true;
  # programs._1password-shell-plugins.plugins = with pkgs; [];
}
