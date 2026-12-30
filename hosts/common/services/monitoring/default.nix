{...}: {
  imports = [
    ./advisories.nix
    ./alerts.nix
    ./grafana.nix
    ./loki.nix
    ./prometheus.nix
    ./tarpit.nix
  ];
}
