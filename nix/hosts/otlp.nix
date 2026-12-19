{ config, ... }:
let
  host = "otlp.k8s.kevinastone.com";
in
{
  flake.aspects.otlp = {
    includes = [
      (config.flake.aspects.vector._.otlp "https://${host}/v1/metrics")
    ];

    provides = {
      # For remote/jump hosts routing over WireGuard instead of HTTPS ingress
      tunnel.includes = [
        (config.flake.aspects.vector._.otlp "http://${host}:4318/v1/metrics")
      ];

      # Reverse proxy exposing OTLP over WireGuard on the bound address
      proxy = bindAddress: {
        includes = [
          (config.flake.aspects.otlp-proxy._.for {
            inherit bindAddress;
            upstreamHost = host;
          })
        ];
      };
    };
  };
}
