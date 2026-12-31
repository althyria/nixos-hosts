{config, ...}: let
  alertmanager = config.services.prometheus.alertmanager;

  alert = name: wait: summary: expr: {
    alert = name;
    inherit expr;
    "for" = wait;
    annotations = {inherit summary;};
  };

  # Discord sees these, so they only name a host or site and what's wrong with it.
  rules = [
    (alert "Host is down" "5m" "{{ $labels.instance }} doesn't answer" ''
      up{job="node"} == 0
    '')
    (alert "Site is down" "5m" "{{ $labels.instance }} doesn't answer" ''
      probe_success{job="sites"} == 0
    '')
    # It looks back, so we hear about an outage once we're online again.
    (alert "Connection is bad" "0m"
      "{{ $labels.instance }} answered {{ $value | humanizePercentage }} of our pings" ''
        avg_over_time(probe_success{job="internet"}[15m]) < 0.9
      '')
    (alert "Certificate runs out" "1h"
      "{{ $labels.instance }} has {{ $value | humanizeDuration }} left" ''
        probe_ssl_earliest_cert_expiry{job="sites"} - time() < 14 * 86400
      '')
    (alert "Unit failed" "5m" "{{ $labels.name }} on {{ $labels.instance }}" ''
      node_systemd_unit_state{state="failed", name!="pull-deploy.service"} == 1
    '')
    # It tries again every few minutes, so it isn't in the failed state all the time.
    (alert "Deploy failed" "0m" "{{ $labels.instance }} can't deploy itself, or rolled back" ''
      max_over_time(node_systemd_unit_state{state="failed", name="pull-deploy.service"}[15m]) == 1
    '')
    (alert "Backup is late" "0m" "{{ $labels.instance }} didn't start one for over 36 hours" ''
      time() - (node_systemd_timer_last_trigger_seconds{name="borgmatic.timer"} > 0) > 36 * 3600
    '')
    (alert "Restore test is late" "0m" "{{ $labels.instance }} didn't start one for over 40 days" ''
      time() - (node_systemd_timer_last_trigger_seconds{name="borgmatic-restore-test.timer"} > 0)
        > 40 * 86400
    '')
    (alert "Backup hangs" "6h" "{{ $labels.instance }} has been busy for 6 hours" ''
      node_systemd_unit_state{state="activating", name="borgmatic.service"} == 1
    '')
    # Only while that version still runs, so it's solved as soon as we've updated.
    (alert "Security hole" "0m"
      ("{{ $labels.service }} {{ $labels.version }} on {{ $labels.host }}: "
        + "{{ $labels.severity }}, {{ $labels.fix }}") ''
        service_security_holes and on (host, service, version)
          label_replace(service_version_info, "host", "$1", "instance", "(.*)")
      '')
    (alert "Disk is nearly full" "15m"
      "{{ $labels.instance }}:{{ $labels.mountpoint }} has {{ $value | humanizePercentage }} left"
      ''
        node_filesystem_avail_bytes{fstype=~"ext4|vfat", mountpoint!="/nix/store"}
          / node_filesystem_size_bytes < 0.1
      '')
    # Our guests' disks can promise more than kanto has. Once it's full, they all stop.
    (alert "Shared disk space is nearly full" "15m"
      "{{ $labels.instance }} has used {{ $value | humanizePercentage }} of its {{ $labels.part }}"
      ''
        lvm_thin_pool_used_ratio > 0.8
      '')
    (alert "Disk is failing" "0m" "{{ $labels.instance }}:{{ $labels.disk }} says so itself" ''
      smartmon_device_smart_healthy == 0
    '')
    # A disk can hold only so many files, and Nix has a lot of tiny ones.
    (alert "Disk is running out of files" "15m"
      "{{ $labels.instance }}:{{ $labels.mountpoint }} has {{ $value | humanizePercentage }} left"
      ''
        node_filesystem_files_free{fstype="ext4", mountpoint!="/nix/store"}
          / node_filesystem_files < 0.1
      '')
    (alert "Memory is nearly full" "15m"
      "{{ $labels.instance }} has {{ $value | humanizePercentage }} left" ''
        node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes < 0.1
      '')
  ];

  discord = name: webhook: {
    inherit name;
    discord_configs = [
      {
        webhook_url_file = "/run/credentials/alertmanager.service/${webhook}";
        username = "kanto";
        title =
          ''{{ if eq .Status "firing" }}🔴{{ else }}🟢 Solved:{{ end }} ''
          + "{{ .CommonLabels.alertname }}";
        message = ''
          {{ range .Alerts.Firing }}- {{ .Annotations.summary }}
          {{ end }}{{ range .Alerts.Resolved }}- ~~{{ .Annotations.summary }}~~
          {{ end }}'';
      }
    ];
  };
in {
  services.prometheus = {
    rules = [
      (builtins.toJSON {
        groups = [
          {
            name = "lab";
            inherit rules;
          }
        ];
      })
    ];

    alertmanagers = [
      {static_configs = [{targets = ["127.0.0.1:${toString alertmanager.port}"];}];}
    ];

    alertmanager = {
      enable = true;
      listenAddress = "127.0.0.1";
      # We only have one, so it doesn't need to look for others.
      extraFlags = ["--cluster.listen-address="];

      configuration = {
        # One message for each kind of problem, repeated daily until it's solved.
        route = {
          receiver = "discord";
          group_by = ["alertname"];
          group_wait = "1m";
          group_interval = "5m";
          repeat_interval = "1d";
          # These can wait for our coffee, so they have a channel of their own.
          routes = [
            {
              receiver = "security";
              matchers = [''alertname="Security hole"''];
            }
          ];
        };

        receivers = [
          (discord "discord" "discord-webhook")
          (discord "security" "security-webhook")
        ];
      };
    };
  };

  # Its user only exists while it runs, so systemd hands it the secrets.
  systemd.services.alertmanager.serviceConfig.LoadCredential = [
    "discord-webhook:${config.age.secrets.discord-webhook.path}"
    "security-webhook:${config.age.secrets.security-webhook.path}"
  ];
}
