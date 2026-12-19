{
  flake.aspects.otlp-proxy.provides.for =
    {
      bindAddress,
      upstreamHost,
      port ? 4318,
    }:
    {
      nixos =
        { lib, ... }:
        {
          # Allow Caddy to bind to VPN/virtual IPs before the interface comes up
          boot.kernel.sysctl."net.ipv4.ip_nonlocal_bind" = lib.mkDefault 1;

          services.caddy = {
            enable = true;
            virtualHosts.":${toString port}".extraConfig = ''
              bind ${bindAddress}
              log
              reverse_proxy ${upstreamHost}:${toString port} {
                header_up Host ${upstreamHost}
              }
            '';
          };

          networking.firewall.allowedTCPPorts = [ port ];
        };
    };
}
