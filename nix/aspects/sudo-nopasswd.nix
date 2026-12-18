{
  flake.aspects.sudo-nopasswd = {
    darwin =
      { config, lib, ... }:
      let
        mkRule = path: "%admin ALL=(ALL) NOPASSWD: ${path}";
        paths = lib.concatMap (cfg: cfg.sudo.nopasswd.paths or [ ]) (
          lib.attrValues config.home-manager.users
        );
        rules = map mkRule paths;
      in
      {
        key = "nix/aspects/sudo-nopasswd.nix#darwin";

        config = lib.mkIf (config ? home-manager && rules != [ ]) {
          security.sudo.extraConfig = lib.concatStringsSep "\n" rules;
        };
      };

    homeManager =
      { lib, config, ... }:
      let
        inherit (lib)
          literalExpression
          mkOption
          types
          ;
        inherit (config.home) profileDirectory;
        cfg = config.sudo.nopasswd;
        getExecutable =
          item:
          if lib.isString item then item else item.meta.mainProgram or (throw "No main program for ${item}");
      in
      {
        key = "nix/aspects/sudo-nopasswd.nix#homeManager";

        options.sudo.nopasswd.executables = mkOption {
          type = with types; listOf (either str package);
          default = [ ];
          example = literalExpression ''
            [
              pkgs.htop
              "reboot"
              "shutdown"
              "halt"
              "poweroff"
            ]
          '';
          description = ''
            List of executables to allow to run under sudo without a password
          '';
        };

        options.sudo.nopasswd.paths = mkOption {
          internal = true;
          type = with types; listOf str;
          default = [ ];
        };

        config.sudo.nopasswd.paths = lib.forEach cfg.executables (
          item:
          lib.pipe item [
            getExecutable
            (item: "${profileDirectory}/bin/${item}")
          ]
        );
      };
  };
}
