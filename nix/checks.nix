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

      nixosChecks = lib.mapAttrs' (
        name: cfg: lib.nameValuePair "nixos-${name}" cfg.config.system.build.toplevel
      ) nixosHosts;

      diskoChecks = lib.mapAttrs' (
        name: cfg: lib.nameValuePair "disko-${name}" cfg.config.system.build.diskoScript
      ) (lib.filterAttrs (_: cfg: (cfg.config.disko.devices.disk or { }) != { }) nixosHosts);

      darwinChecks = lib.mapAttrs' (name: cfg: lib.nameValuePair "darwin-${name}" cfg.system) (
        filterBySystem (config.flake.darwinConfigurations or { })
      );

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
        nixosChecks
        // diskoChecks
        // darwinChecks
        // {
          sops-encrypted = sopsCheck;
        };
    };
}
