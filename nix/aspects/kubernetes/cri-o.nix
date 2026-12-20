{ config, ... }:
{
  flake.aspects.cri-o.nixos =
    { lib, pkgs, ... }:
    {
      key = "nix/aspects/kubernetes/cri-o.nix#nixos";

      nixpkgs.overlays = [ config.flake.overlays.cri-o ];

      # Prevent pods from falling back to CRI-O's default 10.85.0.0/16 bridge before Cilium
      # installs 05-cilium.conflist (and stop nixos-rebuild from restoring them after Cilium
      # renames them to *.cilium_bak).
      environment.etc."cni/net.d/10-crio-bridge.conflist".enable = lib.mkForce false;
      environment.etc."cni/net.d/99-loopback.conflist".enable = lib.mkForce false;

      virtualisation.cri-o = {
        enable = true;
        settings.crio.network.plugin_dirs = [
          "${pkgs.cni-plugins}/bin"
          "/opt/cni/bin"
        ];
      };

      virtualisation.containers.registries.settings = {
        unqualified-search-registries = [ "docker.io" ];
        registry = [
          {
            location = "docker.io";
            mirror = [
              { location = "mirror.gcr.io"; }
            ];
          }
        ];
      };
    };
}
