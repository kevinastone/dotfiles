{ config, lib, ... }:
let
  cfg = config.k8sCluster;

  stripCidr = cidr: lib.head (lib.splitString "/" cidr);

  backendNodes = map (entry: {
    inherit (entry) name;
    address = stripCidr entry.value.address;
  }) (lib.sort (a: b: a.value.priority > b.value.priority) (lib.attrsToList cfg.nodes));
in
{
  options.k8sCluster = {
    vip = lib.mkOption {
      type = lib.types.str;
      default = "192.168.120.3";
      description = "Keepalived/HAProxy control-plane virtual IP";
    };

    vlanId = lib.mkOption {
      type = lib.types.ints.between 1 4094;
      default = 120;
      description = "802.1Q VLAN ID for the Kubernetes cluster network";
    };

    gateway = lib.mkOption {
      type = lib.types.str;
      default = "192.168.120.1";
      description = "Default gateway on the Kubernetes VLAN";
    };

    nodes = lib.mkOption {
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
  };

  config = {
    colmena.hosts = lib.mapAttrs (_: _: {
      tags = [
        "k8s"
        "home"
      ];
    }) cfg.nodes;

    flake.aspects.k8s-cluster.provides.node =
      name:
      let
        node = cfg.nodes.${name};
      in
      {
        includes = with config.flake.aspects; [
          (kubernetes._.control-plane {
            inherit (cfg) vip;
            nodeAddress = stripCidr node.address;
            pkiSopsFile = ./pki.sops.yaml;
          })
          (kubernetes._.cluster-ip {
            inherit (node) priority;
            inherit (cfg) vip;
            interface = "${node.device}.${toString cfg.vlanId}";
            nodes = backendNodes;
          })
          (networkd._.vlan {
            inherit (node) device address;
            inherit (cfg) gateway;
            id = cfg.vlanId;
          })
        ];
      };
  };
}
