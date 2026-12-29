{
  config,
  lib,
  ...
}: {
  imports = [../../../common/optional/borgbase.nix];

  services.borgmatic = {
    enable = true;

    settings = {
      # Directories to backup to BorgBase.
      source_directories = [
        # media-player
        "/srv/containers/jellyfin"
        "/srv/containers/navidrome"
        # *arr
        "/srv/containers/prowlarr"
        "/srv/containers/lidarr"
        "/srv/containers/radarr"
        "/srv/containers/sonarr"
        # torrents
        "/srv/containers/qbittorrent"
      ];

      # Use hook and exclude raw files.
      sqlite_databases = [
        {
          name = "jellyfin";
          path = "/srv/containers/jellyfin/config/data/jellyfin.db";
        }
        {
          name = "navidrome";
          path = "/srv/containers/navidrome/navidrome.db";
        }
        {
          name = "prowlarr";
          path = "/srv/containers/prowlarr/prowlarr.db";
        }
        {
          name = "lidarr";
          path = "/srv/containers/lidarr/lidarr.db";
        }
        {
          name = "radarr";
          path = "/srv/containers/radarr/radarr.db";
        }
        {
          name = "sonarr";
          path = "/srv/containers/sonarr/sonarr.db";
        }
      ];
      exclude_patterns = [
        "/srv/containers/jellyfin/config/data/jellyfin.db*"
        "/srv/containers/navidrome/navidrome.db*"
        "/srv/containers/navidrome/cache"
        "/srv/containers/prowlarr/prowlarr.db*"
        "/srv/containers/lidarr/lidarr.db*"
        "/srv/containers/radarr/radarr.db*"
        "/srv/containers/sonarr/sonarr.db*"
      ];

      # Our borgbase rrepository.
      repositories = [
        {
          path = "ssh://n5sl1kr8@n5sl1kr8.repo.borgbase.com/./repo";
          label = "celadon on BorgBase";
        }
      ];

      # Miscellanious configuration options.
      compression = "auto,zstd";
      encryption_passphrase = "{credential file /etc/borgmatic/passphrase.txt}";
      archive_name_format = "{hostname}-{now:%Y-%m-%d-%H%M%S}";
      ssh_command = "ssh -i ${config.age.secrets.borg-ssh-key.path}";

      # Number of times to retry a failing backup before giving up.
      retries = 5;
      retry_wait = 5;

      keep_daily = 3;
      keep_weekly = 4;
      keep_monthly = 12;
    };
  };

  # We use agenix-rekey this is unnessecary.
  systemd.services.borgmatic.serviceConfig.LoadCredentialEncrypted = lib.mkForce "";
}
