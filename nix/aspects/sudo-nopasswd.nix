let
  mkDarwin =
    items:
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      getName =
        hmConfig: item:
        if builtins.isString item then
          item
        else
          let
            pkg = item {
              inherit pkgs;
              config = hmConfig;
            };
          in
          pkg.meta.mainProgram or (throw "No main program for ${pkg}");
      rulesForUser =
        hmConfig:
        map (
          item: "%admin ALL=(ALL) NOPASSWD: ${hmConfig.home.profileDirectory}/bin/${getName hmConfig item}"
        ) items;
      rules = lib.concatMap rulesForUser (lib.attrValues (config.home-manager.users or { }));
    in
    {
      security.sudo.extraConfig = lib.mkIf (rules != [ ]) (lib.concatStringsSep "\n" rules);
    };
in
{
  flake.aspects.sudo-nopasswd.provides = {
    executable = item: {
      darwin = mkDarwin [ item ];
    };
    executables = items: {
      darwin = mkDarwin items;
    };
  };
}
