{
  config,
  lib,
  hostDir,
  hostname,
  ...
}: let
  inherit (lib) mkOption types;
  cfg = config.backups;

  databases = lib.mapAttrsToList (name: path: {inherit name path;}) cfg.sqliteDatabases;
  # A raw copy of a live database can be corrupt, so we only keep the dump.
  exclude = map (database: "${database.path}*") databases ++ cfg.exclude;
in {
  # Nightly backups to BorgBase. Each host says what to back up in its backups.nix.
  options.backups = {
    repository = mkOption {
      type = types.str;
      example = "gwqqfm0h";
      description = "ID of this host's BorgBase repository.";
    };

    directories = mkOption {
      type = types.listOf types.str;
      description = "Files and directories to back up.";
    };

    exclude = mkOption {
      type = types.listOf types.str;
      default = [];
      description = "Patterns to leave out.";
    };

    sqliteDatabases = mkOption {
      type = types.attrsOf types.str;
      default = {};
      example = {forgejo = "/var/lib/forgejo/data/forgejo.db";};
      description = "SQLite databases to dump, by name. Their raw files are left out.";
    };
  };

  config = {
    age.secrets = {
      borg-ssh-key.rekeyFile = hostDir + "/secrets/borg-ssh-key.age";

      borgmatic-passphrase = {
        rekeyFile = hostDir + "/secrets/borgmatic-passphrase.age";
        path = "/etc/borgmatic/passphrase.txt";
      };
    };

    services.borgmatic = {
      enable = true;

      settings = {
        source_directories = cfg.directories;
        sqlite_databases = lib.mkIf (databases != []) databases;
        exclude_patterns = lib.mkIf (exclude != []) exclude;

        repositories = [
          {
            path = "ssh://${cfg.repository}@${cfg.repository}.repo.borgbase.com/./repo";
            label = "${hostname} on BorgBase";
          }
        ];

        compression = "auto,zstd";
        encryption_passphrase = "{credential file /etc/borgmatic/passphrase.txt}";
        archive_name_format = "{hostname}-{now:%Y-%m-%d-%H%M%S}";
        ssh_command = "ssh -i ${config.age.secrets.borg-ssh-key.path}";

        # Ride out short network problems.
        retries = 5;
        retry_wait = 5;

        keep_daily = 3;
        keep_weekly = 4;
        keep_monthly = 12;
      };
    };

    # The passphrase comes from agenix, so drop the encrypted credential the unit expects.
    systemd.services.borgmatic.serviceConfig.LoadCredentialEncrypted = lib.mkForce "";

    # Off until we have onsite backups. BorgBase refuses us for now, which makes runs hang.
    systemd.services.borgmatic.enable = false;
    systemd.timers.borgmatic.enable = false;

    # Never deploy in the middle of a backup.
    services.pull-deploy.waitFor = ["borgmatic.service"];

    # Trust BorgBase up front, so the first backup of a fresh host isn't refused.
    programs.ssh.knownHosts."*.repo.borgbase.com".publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMS3185JdDy7ffnr0nLWqVy8FaAQeVh1QYUSiNpW5ESq";
  };
}
