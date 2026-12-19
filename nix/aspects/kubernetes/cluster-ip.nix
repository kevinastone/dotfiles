{
  flake.aspects.kubernetes.provides.cluster-ip =
    {
      vip,
      interface,
      priority,
      nodes,
      frontendPort ? 16443,
      backendPort ? 6443,
      virtualRouterId ? 101,
      authPass ? "1111",
      statsEnabled ? true,
      statsPort ? 8404,
    }:
    {
      nixos =
        { config, lib, ... }:
        let
          backendServers = lib.concatMapStringsSep "\n" (
            node: "    server ${node.name} ${node.address}:${toString backendPort} check"
          ) nodes;
        in
        {
          boot.kernel.sysctl."net.ipv4.ip_nonlocal_bind" = 1;

          services.haproxy = {
            enable = true;
            config = ''
              global
                  user haproxy
                  group haproxy

              defaults
                  mode tcp
                  log global
                  retries 3
                  timeout connect 5000ms
                  timeout server 1h
                  timeout client 1h

              frontend kubeapi
                  bind ${vip}:${toString frontendPort} transparent
                  option tcplog
                  mode tcp
                  default_backend kubeapi-master-nodes

              backend kubeapi-master-nodes
                  mode tcp
                  balance roundrobin

                  option httpchk
                  http-check send meth GET uri /readyz ver HTTP/1.1 hdr Host ${vip}
                  http-check expect status 200

                  default-server check check-ssl verify none inter 2s downinter 1s rise 2 fall 2 slowstart 60s maxconn 250 maxqueue 256 weight 100

              ${backendServers}
            ''
            + lib.optionalString statsEnabled ''

              listen stats
                  mode http
                  bind 127.0.0.1:${toString statsPort}
                  stats enable
                  stats uri /
                  stats refresh 5s
            '';
          };

          services.keepalived = {
            enable = true;
            enableScriptSecurity = true;
            openFirewall = true;
            extraGlobalDefs = ''
              router_id ${config.networking.hostName}
              script_user root
            '';
            extraConfig = ''
              vrrp_track_process track_haproxy {
                  process haproxy
              }
            '';
            vrrpInstances.VI_1 = {
              state = "BACKUP";
              inherit interface virtualRouterId priority;
              virtualIps = [
                { addr = vip; }
              ];
              extraConfig = ''
                advert_int 1
                authentication {
                    auth_type PASS
                    auth_pass ${authPass}
                }
                track_process {
                    track_haproxy
                }
              '';
            };
          };
        };
    };
}
