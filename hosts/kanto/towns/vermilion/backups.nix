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
        "/var/lib/traefik"
        "/var/lib/crowdsec"
        "/var/lib/authelia-main"
      ];

      # Use hook and exclude raw files.
      sqlite_databases = [{
        name = "authelia";
        path = "/var/lib/authelia-main/db.sqlite3";
      }];
      exclude_patterns = ["/var/lib/authelia-main/db.sqlite3*"];

      # Our borgbase rrepository.
      repositories = [
        {
          path = "ssh://ezrdcyum@ezrdcyum.repo.borgbase.com/./repo";
          label = "vermilion on BorgBase";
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
