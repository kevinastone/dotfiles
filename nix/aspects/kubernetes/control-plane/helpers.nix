{ lib, ... }:
let
  inherit (import ../../_lib.nix { inherit lib; }) writeNuBin;
in
{
  flake.aspects.kubernetes.provides.helpers.nixos =
    { config, pkgs, ... }:
    {
      environment.systemPackages = [
        (writeNuBin pkgs {
          script = ./k8s-init.nu;
          runtimeInputs = [ pkgs.kubernetes ];
          env.KUBEADM_INIT_CONFIG = config.sops.templates."kubeadm-init.yaml".path;
        })
        (writeNuBin pkgs {
          script = ./k8s-join.nu;
          runtimeInputs = [ pkgs.kubernetes ];
          env.KUBEADM_JOIN_CONFIG = config.sops.templates."kubeadm-join.yaml".path;
        })
      ];
    };
}
