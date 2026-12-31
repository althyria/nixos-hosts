{...}: {
  imports = [
    ./advisories.nix
    ./alerts.nix
    ./grafana.nix
    ./internet.nix
    ./jellyfin.nix
    ./loki.nix
    ./prometheus.nix
    ./tarpit.nix
    ./watcher.nix
  ];

  # A deploy that breaks one of them is rolled back, as we'd stop hearing about everything else.
  services.pull-deploy.healthUrls = [
    "http://127.0.0.1:9090/-/healthy" # Prometheus
    "http://127.0.0.1:9093/-/healthy" # Alertmanager
    "http://127.0.0.1:3100/ready" # Loki
    "http://127.0.0.1:3000/api/health" # Grafana
  ];
}
