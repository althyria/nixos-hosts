{
  config,
  lib,
  pkgs,
  ...
}: let
  players = ["jellyfin" "navidrome"];

  # Measures what they really send, as Jellyfin once counted a forgotten session for hours. It takes
  # ten minutes, as a player fetches a whole song at once. Pausing for longer counts as done.
  is-watching = pkgs.writeShellApplication {
    name = "is-watching";
    runtimeInputs = [config.virtualisation.docker.package pkgs.coreutils pkgs.gawk];
    text = ''
      sent() {
        for player in ${toString players}; do
          pid=$(docker inspect --format '{{.State.Pid}}' "$player")
          cat "/proc/$pid/net/dev"
        done | awk '/:/ && $1 != "lo:" {bytes += $10} END {printf "%d", bytes}'
      }

      before=$(sent)
      sleep 600
      # When idle, each sends about 1 MB in that time. Music at 128 kbit/s is over 9 MB.
      (($(sent) - before > 5000000))
    '';
  };
in {
  # A deploy can restart them in the middle of a film.
  services.pull-deploy = {
    waitWhile = lib.getExe is-watching;
    healthUrls = [
      "http://127.0.0.1:8096/health" # Jellyfin
      "http://127.0.0.1:4533/ping" # Navidrome
    ];
  };
}
