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
      "/srv/containers/bazarr"
      # Torrents
      "/srv/containers/qbittorrent"
      # Requests
      "/srv/containers/seerr"
    ];
    exclude = ["/srv/containers/navidrome/cache"];
    sqliteDatabases = {
      jellyfin = "/srv/containers/jellyfin/config/data/jellyfin.db";
      navidrome = "/srv/containers/navidrome/navidrome.db";
      prowlarr = "/srv/containers/prowlarr/prowlarr.db";
      lidarr = "/srv/containers/lidarr/lidarr.db";
      radarr = "/srv/containers/radarr/radarr.db";
      sonarr = "/srv/containers/sonarr/sonarr.db";
      bazarr = "/srv/containers/bazarr/db/bazarr.db";
      seerr = "/srv/containers/seerr/db/db.sqlite3";
    };
  };
}
