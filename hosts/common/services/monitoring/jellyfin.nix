{
  config,
  pkgs,
  ...
}: let
  exporter = config.services.prometheus.exporters.json;
  service = "prometheus-json-exporter";
in {
  # Counts who's watching, so we know when a restart would stop someone's film.
  services.prometheus.exporters.json = {
    enable = true;
    listenAddress = "127.0.0.1";
    configFile = (pkgs.formats.yaml {}).generate "json-exporter.yml" {
      modules.jellyfin = {
        metrics = [
          {
            # One for each stream. Who watches and what stays out of it.
            name = "jellyfin_stream";
            type = "object";
            path = "{[?(@.NowPlayingItem)]}";
            labels.session = "{.Id}";
            values.playing = "1";
          }
        ];
        http_client_config.authorization = {
          type = "MediaBrowser";
          credentials_file = "/run/credentials/${service}.service/jellyfin";
        };
      };
    };
  };

  systemd.services.${service}.serviceConfig.LoadCredential = [
    "jellyfin:${config.age.secrets.jellyfin-api-key.path}"
  ];

  services.prometheus.scrapeConfigs = [
    {
      job_name = "jellyfin";
      metrics_path = "/probe";
      params = {
        module = ["jellyfin"];
        target = ["http://celadon.home.arpa:8096/Sessions?activeWithinSeconds=120"];
      };
      static_configs = [
        {
          targets = ["127.0.0.1:${toString exporter.port}"];
          labels.instance = "celadon";
        }
      ];
    }
  ];
}
