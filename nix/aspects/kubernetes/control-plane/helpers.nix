{ lib, ... }:
{
  flake.aspects.kubernetes.provides.helpers.nixos =
    { config, pkgs, ... }:
    let
      writeNuBin =
        {
          script,
          env ? { },
        }:
        let
          name = lib.removeSuffix ".nu" (baseNameOf script);
          writer = pkgs.writers.makeScriptWriter {
            interpreter = "${pkgs.nushell}/bin/nu";
            makeWrapperArgs = [
              "--prefix"
              "PATH"
              ":"
              (lib.makeBinPath [ pkgs.kubernetes ])
            ]
            ++ lib.concatLists (
              lib.mapAttrsToList (k: v: [
                "--set"
                k
                v
              ]) env
            );
          };
        in
        writer "/bin/${name}" (builtins.readFile script);
    in
    {
      environment.systemPackages = [
        (writeNuBin {
          script = ./k8s-init.nu;
          env.KUBEADM_INIT_CONFIG = config.sops.templates."kubeadm-init.yaml".path;
        })
        (writeNuBin {
          script = ./k8s-join.nu;
          env.KUBEADM_JOIN_CONFIG = config.sops.templates."kubeadm-join.yaml".path;
        })
      ];
    };
}
