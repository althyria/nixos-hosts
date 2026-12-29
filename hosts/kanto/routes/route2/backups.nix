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
        "/var/lib/immich"
      ];
      exclude_patterns = [
        "/var/lib/immich/thumbs/*"
        "/var/lib/immich/encoded-video/*"
      ];

      postgresql_databases = [{
        name = "immich";
        format = "custom";
        username = "postgres";
      }];

      # Our borgbase rrepository.
      repositories = [
        {
          path = "ssh://qgzch88i@qgzch88i.repo.borgbase.com/./repo";
          label = "route2 on BorgBase";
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

