{ lib, ... }:
{
  options.flake.lib = lib.mkOption {
    type = lib.types.lazyAttrsOf lib.types.raw;
    default = { };
    description = "Shared flake library helpers";
  };

  config.flake.lib = {
    sshKeyFiles = lib.fileset.toList (lib.fileset.fileFilter (file: file.hasExt "pub") ./keys);

    mkUserDirs =
      config: user: dirs:
      let
        resolvedUser = if user != null then user else config.system.primaryUser;
        group = config.users.users.${resolvedUser}.group;
      in
      map (dir: "d ${dir} 0775 ${resolvedUser} ${group} -") dirs;

    writeNuBin =
      pkgs:
      {
        script,
        name ? lib.removeSuffix ".nu" (baseNameOf script),
        libDir ? null,
        runtimeInputs ? [ ],
        env ? { },
      }:
      let
        makeWrapperArgs =
          lib.optionals (runtimeInputs != [ ]) [
            "--prefix"
            "PATH"
            ":"
            (lib.makeBinPath runtimeInputs)
          ]
          ++ lib.optionals (libDir != null) [
            "--prefix"
            "NU_LIB_DIRS"
            ":"
            "${libDir}"
          ]
          ++ lib.concatLists (
            lib.mapAttrsToList (k: v: [
              "--set"
              k
              v
            ]) env
          );
        writer = pkgs.writers.makeScriptWriter (
          {
            interpreter = "${pkgs.nushell}/bin/nu";
          }
          // lib.optionalAttrs (makeWrapperArgs != [ ]) {
            inherit makeWrapperArgs;
          }
        );
      in
      writer "/bin/${name}" (builtins.readFile script);
  };
}
