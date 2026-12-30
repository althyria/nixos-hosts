{
  config,
  lib,
  hostDir,
  hostname,
  pkgs,
  ...
}: let
  inherit (lib) mkOption types;
  cfg = config.backups;

  databases = lib.mapAttrsToList (name: path: {inherit name path;}) cfg.sqliteDatabases;
  # A raw copy of a live database can be corrupt, so we only keep the dump.
  exclude = map (database: "${database.path}*") databases ++ cfg.exclude;

  postgresNames = map (database: database.name) (
    config.services.borgmatic.settings.postgresql_databases or []
  );

  # Only a backup we can restore is one. This reads all of the newest one, but writes nothing back.
  restoreTest = pkgs.writeShellApplication {
    name = "borgmatic-restore-test";
    runtimeInputs =
      [pkgs.borgmatic pkgs.findutils pkgs.openssh pkgs.sqlite]
      ++ lib.optional (postgresNames != []) config.services.postgresql.package;
    text = ''
      sqlite_databases=(${lib.escapeShellArgs (lib.attrNames cfg.sqliteDatabases)})
      postgres_databases=(${lib.escapeShellArgs postgresNames})

      tmp=$(mktemp --directory)
      trap 'rm -rf "$tmp"' EXIT

      echo "reading every file of the newest backup"
      borgmatic check --repository onsite --only extract --force

      borgmatic extract --repository onsite --archive latest --path borgmatic --destination "$tmp"

      # Prints where the dump of a database is, and fails if there isn't one.
      dump_of() {
        find "$tmp" -type f -path "*/$1/*" -name "$2" -size +0 -print -quit | grep .
      }

      for name in "''${sqlite_databases[@]}"; do
        echo "restoring $name"
        dump=$(dump_of sqlite_databases "$name")
        sqlite3 -bail "$tmp/test.db" < "$dump"
        [[ $(sqlite3 "$tmp/test.db" "pragma integrity_check") == ok ]]
        [[ $(sqlite3 "$tmp/test.db" "select count(*) from sqlite_schema") -gt 0 ]]
        rm "$tmp/test.db"
      done

      for name in "''${postgres_databases[@]}"; do
        echo "reading $name"
        pg_restore --file=/dev/null "$(dump_of postgresql_databases "$name")"
      done

      echo "the newest backup can be restored"
    '';
  };

  # BorgBase refuses us until its invoice is paid, which makes runs hang.
  offsite = false;
in {
  # Nightly backups to route4 and BorgBase. Each host says what to back up in its backups.nix.
  options.backups = {
    repository = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "gwqqfm0h";
      description = "ID of this host's BorgBase repository, null to only back up onsite.";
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
      borg-ssh-key = {
        rekeyFile = hostDir + "/secrets/borg-ssh-key.age";
        # route4 needs the public key, so that goes in keys/borg.
        generator.script = {pkgs, ...}: ''
          tmp=$(mktemp -d -p "''${XDG_RUNTIME_DIR-}")
          trap 'rm -rf "$tmp"' EXIT
          ${pkgs.openssh}/bin/ssh-keygen -q -t ed25519 -N "" -C root@${hostname} -f "$tmp/key"
          cp "$tmp/key.pub" keys/borg/${hostname}.pub
          cat "$tmp/key"
        '';
      };

      borgmatic-passphrase = {
        rekeyFile = hostDir + "/secrets/borgmatic-passphrase.age";
        path = "/etc/borgmatic/passphrase.txt";
        # Words, as we may have to type it to restore.
        generator.script = {pkgs, ...}: "${pkgs.xkcdpass}/bin/xkcdpass --numwords=12";
      };
    };

    services.borgmatic = {
      enable = true;

      settings = {
        source_directories = cfg.directories;
        sqlite_databases = lib.mkIf (databases != []) databases;
        exclude_patterns = lib.mkIf (exclude != []) exclude;

        # Onsite goes first, as a hanging connection to BorgBase holds up everything after it.
        repositories =
          [
            {
              path = "ssh://borg@route4.home.arpa/./.";
              label = "onsite";
            }
          ]
          ++ lib.optional (offsite && cfg.repository != null) {
            path = "ssh://${cfg.repository}@${cfg.repository}.repo.borgbase.com/./repo";
            label = "borgbase";
          };

        # When a server doesn't answer, the database dumps wait forever for borg to read them.
        # So ask it first, then only that server fails and the next one still gets its backup.
        commands = [
          {
            before = "repository";
            when = ["create"];
            run = [
              (lib.concatStringsSep " " [
                "${pkgs.coreutils}/bin/timeout 2m"
                "${lib.getExe pkgs.borgmatic} repo-info --repository {repository_label}"
              ])
            ];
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
    systemd.services.borgmatic.serviceConfig = {
      LoadCredentialEncrypted = lib.mkForce "";
      # A run that hangs anyway would block every night after it.
      TimeoutStartSec = "20h";
    };

    # When this fails, our monitoring sees a failed unit and tells us.
    systemd.services.borgmatic-restore-test = {
      description = "Test whether the newest backup can be restored";
      wants = ["network-online.target"];
      # They can't both use the repository.
      after = ["network-online.target" "borgmatic.service"];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = lib.getExe restoreTest;
        PrivateTmp = true;
        ProtectSystem = "full";
        # Backups matter, but not more than what we're using.
        Nice = 19;
        IOSchedulingClass = "idle";
      };
    };

    systemd.timers.borgmatic-restore-test = {
      wantedBy = ["timers.target"];
      timerConfig = {
        # During the day, as backups run at night.
        OnCalendar = "*-*-01 12:00";
        RandomizedDelaySec = "4h";
        Persistent = true;
      };
    };

    # Never deploy in the middle of a backup.
    services.pull-deploy.waitFor = ["borgmatic.service" "borgmatic-restore-test.service"];

    # Trust both servers up front, so the first backup of a fresh host isn't refused.
    programs.ssh.knownHosts."route4.home.arpa".publicKeyFile =
      ../../kanto/routes/route4/ssh_host_ed25519_key.pub;
    programs.ssh.knownHosts."*.repo.borgbase.com".publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMS3185JdDy7ffnr0nLWqVy8FaAQeVh1QYUSiNpW5ESq";
  };
}
