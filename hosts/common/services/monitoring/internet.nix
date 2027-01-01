{config, ...}: let
  inherit (import ../../../dns1/vars.nix) house;
  blackbox = config.services.prometheus.exporters.blackbox;
in {
  # Pings the house router and the internet through dns1. If both fail it's dns1 or its cable, and if
  # only the internet does, it's our provider.
  services.prometheus.scrapeConfigs = [
    {
      job_name = "internet";
      metrics_path = "/probe";
      params.module = ["ping"];
      static_configs = [
        {
          targets = [house.gateway];
          labels.instance = "router";
        }
        {
          targets = ["1.1.1.1"];
          labels.instance = "internet";
        }
      ];
      relabel_configs = [
        {
          source_labels = ["__address__"];
          target_label = "__param_target";
        }
        {
          target_label = "__address__";
          replacement = "127.0.0.1:${toString blackbox.port}";
        }
      ];
    }
  ];

  # NixOS lets it ping, but then takes that away again with an empty limit.
  systemd.services.prometheus-blackbox-exporter.serviceConfig.CapabilityBoundingSet = [
    "CAP_NET_RAW"
  ];
}
