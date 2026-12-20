{ config, lib, ... }:
let
  cluster = {
    vip = "192.168.120.3";
    vlanId = 120;
    gateway = "192.168.120.1";
  };

  stripCidr = cidr: lib.head (lib.splitString "/" cidr);

  backendNodes = map (entry: {
    inherit (entry) name;
    address = stripCidr entry.value.address;
  }) (lib.sort (a: b: a.value.priority > b.value.priority) (lib.attrsToList config.k8sCluster.nodes));
in
{
  options.k8sCluster.nodes = lib.mkOption {
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          address = lib.mkOption {
            type = lib.types.str;
            description = "VLAN IP address with CIDR (e.g. 192.168.120.7/23)";
          };
          priority = lib.mkOption {
            type = lib.types.int;
            description = "Keepalived VRRP priority for this control-plane node";
          };
          device = lib.mkOption {
            type = lib.types.str;
            default = "enp1s0";
            description = "Parent network interface for the k8s VLAN";
          };
        };
      }
    );
    default = { };
    description = "Kubernetes control-plane nodes in the home cluster";
  };

  config = {
    colmena.hosts = lib.mapAttrs (_: _: {
      tags = [
        "k8s"
        "home"
      ];
    }) config.k8sCluster.nodes;

    flake.aspects.k8s-cluster.provides.node =
      name:
      let
        node = config.k8sCluster.nodes.${name};
      in
      {
        includes = with config.flake.aspects; [
          (kubernetes._.control-plane {
            inherit (cluster) vip;
            nodeAddress = stripCidr node.address;
            pkiSopsFile = ./pki.sops.yaml;
          })
          (kubernetes._.cluster-ip {
            inherit (node) priority;
            inherit (cluster) vip;
            interface = "${node.device}.${toString cluster.vlanId}";
            nodes = backendNodes;
          })
          (networkd._.vlan {
            inherit (node) device address;
            inherit (cluster) gateway;
            id = cluster.vlanId;
          })
        ];
      };
  };
}
