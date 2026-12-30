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
}
