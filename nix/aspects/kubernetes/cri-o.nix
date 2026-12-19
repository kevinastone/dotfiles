{
  flake.aspects.cri-o.nixos =
    { pkgs, ... }:
    {
      key = "nix/aspects/kubernetes/cri-o.nix#nixos";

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
