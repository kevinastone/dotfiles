{ config, lib, ... }:
let
  host = "otlp.k8s.kevinastone.com";
in
{
  options.otlp.proxyAddress = lib.mkOption {
    type = lib.types.str;
    description = "Bind/target address of the WireGuard OTLP reverse proxy";
  };

  config.flake.aspects.otlp = {
    includes = [
      (config.flake.aspects.vector._.otlp "https://${host}/v1/metrics")
    ];

    provides = {
      # For remote/jump hosts routing over WireGuard instead of HTTPS ingress
      tunnel.includes = [
        (config.flake.aspects.vector._.otlp "http://${config.otlp.proxyAddress}:4318/v1/metrics")
      ];

      # Reverse proxy exposing OTLP over WireGuard on the configured proxy address
      proxy.includes = [
        (config.flake.aspects.otlp-proxy._.for {
          bindAddress = config.otlp.proxyAddress;
          upstreamHost = host;
        })
      ];
    };
  };
}
