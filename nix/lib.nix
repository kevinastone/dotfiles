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
        completions ? false,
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
        bin = writer "/bin/${name}" (builtins.readFile script);
      in
      if completions then
        pkgs.runCommand name
          {
            nativeBuildInputs = [ pkgs.installShellFiles ];
            meta.mainProgram = name;
          }
          ''
            mkdir -p "$out/bin"
            ln -s "${bin}/bin/${name}" "$out/bin/${name}"
            installShellCompletion --cmd ${lib.escapeShellArg name} \
              --bash <("${bin}/bin/${name}" completions bash) \
              --fish <("${bin}/bin/${name}" completions fish) \
              --zsh <("${bin}/bin/${name}" completions zsh)
          ''
      else
        bin;
  };
}
