{
  config,
  lab,
  ...
}: let
  inherit (config.services.journald) remote;
  port = 3100;
in {
  # Every host sends us its journal, see hosts/common/global/logs.nix.
  services.journald.remote = {
    enable = true;
    # A copy for when Loki is down, which keeps the logs we search in.
    settings.Remote.MaxUse = "1G";
  };

  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s ${lab.subnets.lab} --dport ${toString remote.port} \
      -j nixos-fw-accept
  '';

  # Hands our own journal and those we get to Loki.
  services.alloy = {
    enable = true;
    extraFlags = ["--disable-reporting"];
  };

  environment.etc."alloy/config.alloy".text = ''
    loki.relabel "journal" {
      forward_to = []

      rule {
        source_labels = ["__journal__hostname"]
        target_label  = "host"
      }
      rule {
        source_labels = ["__journal__systemd_unit"]
        target_label  = "unit"
      }
      rule {
        source_labels = ["__journal_priority_keyword"]
        target_label  = "level"
      }
    }

    loki.source.journal "own" {
      forward_to    = [loki.write.local.receiver]
      relabel_rules = loki.relabel.journal.rules
    }

    loki.source.journal "remote" {
      path          = "${remote.output}"
      forward_to    = [loki.write.local.receiver]
      relabel_rules = loki.relabel.journal.rules
    }

    loki.write "local" {
      endpoint {
        url = "http://127.0.0.1:${toString port}/loki/api/v1/push"
      }
    }
  '';

  # Alloy only looks for this when it starts, which is before the first journal arrives.
  systemd.tmpfiles.rules = [
    "d ${remote.output} 0755 systemd-journal-remote systemd-journal-remote -"
  ];

  # The journals we get have a group of their own.
  systemd.services.alloy.serviceConfig.SupplementaryGroups = ["systemd-journal-remote"];

  services.loki = {
    enable = true;
    configuration = {
      auth_enabled = false; # It only listens to us, Grafana asks it for us
      analytics.reporting_enabled = false;

      server = {
        http_listen_address = "127.0.0.1";
        http_listen_port = port;
        grpc_listen_address = "127.0.0.1";
      };

      common = {
        path_prefix = config.services.loki.dataDir;
        replication_factor = 1;
        ring = {
          instance_addr = "127.0.0.1";
          kvstore.store = "inmemory";
        };
        storage.filesystem = {
          chunks_directory = "${config.services.loki.dataDir}/chunks";
          rules_directory = "${config.services.loki.dataDir}/rules";
        };
      };

      # It would look for itself at our network address, where it doesn't listen.
      frontend.address = "127.0.0.1";

      schema_config.configs = [
        {
          from = "2026-12-01";
          store = "tsdb";
          object_store = "filesystem";
          schema = "v13";
          index = {
            prefix = "index_";
            period = "24h";
          };
        }
      ];

      # Long enough to look back at a problem, but not a history of who did what.
      limits_config.retention_period = "30d";
      compactor = {
        working_directory = "${config.services.loki.dataDir}/compactor";
        retention_enabled = true;
        delete_request_store = "filesystem";
      };
    };
  };
}
