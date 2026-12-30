{...}: {
  imports = [
    ./advisories.nix
    ./alerts.nix
    ./grafana.nix
    ./loki.nix
    ./news.nix
    ./prometheus.nix
  ];
}
