{ config, lib, ... }:
let
  sopsFiles = lib.fileset.toList (
    lib.fileset.fileFilter (
      file: file.name != ".sops.yaml" && lib.hasSuffix ".sops.yaml" file.name
    ) ../.
  );
in
{
  perSystem =
    { pkgs, system, ... }:
    let
      filterBySystem = lib.filterAttrs (_: cfg: cfg.config.nixpkgs.hostPlatform.system == system);

      nixosHosts = filterBySystem (config.flake.nixosConfigurations or { });

      diskoChecks = lib.mapAttrs' (
        name: cfg: lib.nameValuePair "disko-${name}" cfg.config.system.build.diskoScript
      ) (lib.filterAttrs (_: cfg: (cfg.config.disko.devices.disk or { }) != { }) nixosHosts);

      # Force full evaluation of darwinConfigurations without building the entire OS closure in CI
      darwinChecks = lib.mapAttrs' (
        name: cfg:
        lib.nameValuePair "eval-darwin-${name}" (
          pkgs.runCommand "eval-darwin-${name}" { } ''
            echo ${lib.escapeShellArg (builtins.unsafeDiscardStringContext cfg.system.drvPath)} > "$out"
          ''
        )
      ) (filterBySystem (config.flake.darwinConfigurations or { }));

      sopsCheck = pkgs.runCommand "check-sops-encrypted" { } ''
        ${lib.concatMapStringsSep "\n" (file: ''
          if ! grep -q '^sops:' ${lib.escapeShellArg "${file}"} || ! grep -q 'ENC\[AES256_GCM,' ${lib.escapeShellArg "${file}"}; then
            echo "ERROR: ${toString file} does not appear to be SOPS-encrypted!" >&2
            exit 1
          fi
        '') sopsFiles}
        touch "$out"
      '';
    in
    {
      checks =
        diskoChecks
        // darwinChecks
        // {
          sops-encrypted = sopsCheck;
        };
    };
}
