{ config, ... }:
{
  flake.aspects.vector = {
    nixos = {
      key = "nix/aspects/services/vector.nix#nixos";

      services.vector = {
        enable = true;
        settings = {
          api.enabled = false;

          sources = {
            host_metrics = {
              type = "host_metrics";
              namespace = "host";
              scrape_interval_secs = 15;
              collectors = [
                "cpu"
                "memory"
                "disk"
                "filesystem"
                "network"
                "load"
                "host"
                "temperature"
              ];
              filesystem.mountpoints.includes = [ "/" ];
            };

            internal_metrics = {
              type = "internal_metrics";
              scrape_interval_secs = 15;
            };
          };

          sinks.prometheus_exporter = {
            type = "prometheus_exporter";
            inputs = [
              "host_metrics"
              "internal_metrics"
            ];
            address = "0.0.0.0:9598";
          };
        };
      };

      networking.firewall.allowedTCPPorts = [ 9598 ];
    };

    provides.otlp = uri: {
      includes = [ config.flake.aspects.vector ];

      nixos.services.vector.settings = {
        data_dir = "/var/lib/vector";
        sinks.opentelemetry = {
          type = "opentelemetry";
          inputs = [ "host_metrics" ];
          protocol = {
            type = "http";
            inherit uri;
            encoding.codec = "otlp";
          };
          healthcheck.enabled = false;
          buffer = {
            type = "disk";
            max_size = 268435488; # 256 MiB (~5 days of host metrics)
            when_full = "drop_newest";
          };
        };
      };
    };
  };
}
