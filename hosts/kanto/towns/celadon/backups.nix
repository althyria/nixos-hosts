{...}: {
  imports = [../../../common/optional/borgmatic.nix];

  backups = {
    repository = "n5sl1kr8";
    directories = [
      # Media players
      "/srv/containers/jellyfin"
      "/srv/containers/navidrome"
      # *arr
      "/srv/containers/prowlarr"
      "/srv/containers/lidarr"
      "/srv/containers/radarr"
      "/srv/containers/sonarr"
      # Torrents
      "/srv/containers/qbittorrent"
    ];
    exclude = ["/srv/containers/navidrome/cache"];
    sqliteDatabases = {
      jellyfin = "/srv/containers/jellyfin/config/data/jellyfin.db";
      navidrome = "/srv/containers/navidrome/navidrome.db";
      prowlarr = "/srv/containers/prowlarr/prowlarr.db";
      lidarr = "/srv/containers/lidarr/lidarr.db";
      radarr = "/srv/containers/radarr/radarr.db";
      sonarr = "/srv/containers/sonarr/sonarr.db";
    };
  };
}
