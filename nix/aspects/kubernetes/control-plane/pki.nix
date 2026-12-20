{ config, lib, ... }:
let
  # Long-lived cluster trust roots (10-year CAs + non-expiring SA key).
  # kubeadm continues managing all 1-year leaf certs per node automatically.
  certs = {
    k8s_ca_crt = "/etc/kubernetes/pki/ca.crt";
    k8s_front_proxy_ca_crt = "/etc/kubernetes/pki/front-proxy-ca.crt";
    k8s_etcd_ca_crt = "/etc/kubernetes/pki/etcd/ca.crt";
    k8s_sa_pub = "/etc/kubernetes/pki/sa.pub";
  };

  keys = {
    k8s_ca_key = "/etc/kubernetes/pki/ca.key";
    k8s_front_proxy_ca_key = "/etc/kubernetes/pki/front-proxy-ca.key";
    k8s_etcd_ca_key = "/etc/kubernetes/pki/etcd/ca.key";
    k8s_sa_key = "/etc/kubernetes/pki/sa.key";
  };

  allSecrets =
    (builtins.attrNames certs)
    ++ (builtins.attrNames keys)
    ++ [
      "k8s_ca_cert_hash"
      "k8s_bootstrap_token"
    ];
in
{
  flake.aspects.kubernetes.provides.pki = sopsFile: {
    includes = [ config.flake.aspects.sops ];

    nixos =
      { config, pkgs, ... }:
      let
        installFiles =
          mode:
          lib.mapAttrsToList (
            secret: dest:
            "${pkgs.coreutils}/bin/install -D -m ${mode} ${
              lib.escapeShellArg config.sops.secrets.${secret}.path
            } ${lib.escapeShellArg dest}"
          );
      in
      {
        sops.secrets = lib.genAttrs allSecrets (_: {
          inherit sopsFile;
        });

        # Copy trust roots as real files into /etc/kubernetes/pki right after sops-nix
        # decrypts them (not symlinks to /run/secrets, which are unreachable inside
        # kube-apiserver/etcd container mounts).
        system.activationScripts.k8s-pki = {
          deps = [ "setupSecrets" ];
          text = lib.concatStringsSep "\n" ((installFiles "0644" certs) ++ (installFiles "0600" keys));
        };
      };
  };
}
