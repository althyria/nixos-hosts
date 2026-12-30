# Our dashboard, as Grafana's JSON. On a phone its panels stack below each other.
{lib}: let
  panel = type: title: size: options: queries: {
    inherit type title;
    gridPos = size;
    datasource = {
      type = "prometheus";
      uid = "prometheus";
    };
    targets =
      lib.imap0 (i: query: {
        refId = "Q${toString i}";
        expr = query.expr;
        legendFormat = query.name or "{{instance}}";
        instant = type != "timeseries";
      })
      queries;
    fieldConfig = {
      defaults = options;
      overrides = [];
    };
  };

  size = x: y: w: h: {inherit x y w h;};

  # Green until the first value, then each color from its value on.
  steps = colors: {
    mode = "absolute";
    steps =
      [
        {
          color = "green";
          value = null;
        }
      ]
      ++ colors;
  };
  from = value: color: {inherit value color;};

  # How many things are wrong, so zero is good.
  problems = {
    noValue = "0";
    thresholds = steps [(from 1 "red")];
  };

  percent = {
    unit = "percent";
    min = 0;
    max = 100;
    thresholds = steps [(from 80 "orange") (from 90 "red")];
  };

  graph = {custom.fillOpacity = 10;};
in {
  uid = "lab";
  title = "Lab";
  timezone = "browser";
  refresh = "1m";
  schemaVersion = 39;
  time = {
    from = "now-24h";
    to = "now";
  };

  panels = [
    (panel "stat" "Hosts down" (size 0 0 6 4) problems [
      {expr = ''count(up{job="node"} == 0)'';}
    ])
    (panel "stat" "Sites down" (size 6 0 6 4) problems [
      {expr = ''count(probe_success{job="sites"} == 0)'';}
    ])
    (panel "stat" "Failed units" (size 12 0 6 4) problems [
      {expr = ''count(node_systemd_unit_state{state="failed"} == 1)'';}
    ])
    (panel "stat" "Alerts" (size 18 0 6 4) problems [
      {expr = ''count(ALERTS{alertstate="firing"})'';}
    ])

    (panel "bargauge" "Disk used" (size 0 4 12 10) percent [
      {
        name = "{{instance}} {{mountpoint}}";
        expr = ''
          100 - 100 * node_filesystem_avail_bytes{fstype="ext4", mountpoint!="/nix/store"}
            / node_filesystem_size_bytes
        '';
      }
    ])
    (panel "bargauge" "Memory used" (size 12 4 12 10) percent [
      {expr = "100 - 100 * node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes";}
    ])

    (panel "timeseries" "Processor" (size 0 14 12 8) (graph // {unit = "percent";}) [
      {expr = ''100 - 100 * avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m]))'';}
    ])
    (panel "timeseries" "Downloaded" (size 12 14 12 8) (graph // {unit = "Bps";}) [
      {
        expr = ''
          sum by (instance) (
            rate(node_network_receive_bytes_total{device=~"e.*|wlan0"}[5m])
          )
        '';
      }
    ])

    (panel "timeseries" "Response time" (size 0 22 12 8) (graph // {unit = "s";}) [
      {expr = ''probe_duration_seconds{job="sites"}'';}
    ])
    (panel "bargauge" "Time since the last backup" (size 12 22 12 8) {
        unit = "s";
        min = 0;
        max = 48 * 3600;
        thresholds = steps [(from (26 * 3600) "orange") (from (36 * 3600) "red")];
      } [
        {expr = ''time() - (node_systemd_timer_last_trigger_seconds{name="borgmatic.timer"} > 0)'';}
      ])

    (panel "stat" "SSH bots today" (size 0 30 6 8) {} [
      {expr = ''sum(increase(endlessh_client_open_count_total[24h]))'';}
    ])
    (panel "stat" "Time they wasted" (size 6 30 6 8) {unit = "s";} [
      {expr = ''sum(increase(endlessh_trapped_time_seconds_total[24h]))'';}
    ])
    (panel "bargauge" "Where they come from" (size 12 30 12 8) {min = 0;} [
      {
        name = "{{country}}";
        expr = ''topk(10, count by (country) (endlessh_client_open_count))'';
      }
    ])
  ];
}
