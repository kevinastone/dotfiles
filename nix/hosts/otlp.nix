{ config, ... }:
let
  host = "otlp.k8s.kevinastone.com";
in
{
  flake.aspects.otlp = {
    includes = [
      (config.flake.aspects.vector._.otlp "https://${host}/v1/metrics")
    ];

    # For remote/jump hosts routing over WireGuard instead of HTTPS ingress
    provides.tunnel.includes = [
      (config.flake.aspects.vector._.otlp "http://${host}:4318/v1/metrics")
    ];
  };
}
