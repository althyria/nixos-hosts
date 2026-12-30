# Everything at a glance. Clicking a Pokémon opens its host.
{
  lib,
  panels,
}:
with panels; {
  title = "Kanto";

  panels = [
    # Our alerts already cover hosts, sites, units, disks, backups and security holes.
    (number "Problems" 4 0 {thresholds = steps colors.green [(from 1 colors.red)];}
      ''count(ALERTS{alertstate="firing"}) or vector(0)'')
    (number "Internet" 4 4 latency (ping "internet"))
    (number "Watching now" 4 8 {
        noValue = "?";
        thresholds = steps colors.blue [];
      }
      ''sum(jellyfin_stream_playing) or 0 * sum(up{job="jellyfin"} == 1)'')
    (number "Oldest backup" 4 12 {
        unit = "s";
        decimals = 1;
        thresholds = steps colors.green [
          (from (26 * 3600) colors.orange)
          (from (36 * 3600) colors.red)
        ];
      }
      ''max(time() - (node_systemd_timer_last_trigger_seconds{name="borgmatic.timer"} > 0))'')
    (number "Bots caught today" 4 16 {thresholds = steps colors.purple [];}
      "sum(increase(endlessh_client_open_count_total[24h]))")
    (number "Time they wasted" 4 20 {
      unit = "s";
      thresholds = steps colors.purple [];
    } "sum(increase(endlessh_trapped_time_seconds_total[24h]))")

    (panel "canvas" "" (size 0 4 16 15) {
        options = {
          inlineEditing = false;
          panZoom = false;
          zoomToContent = false;
          root = import ./map.nix {inherit colors lib;};
        };
        fieldConfig.defaults.thresholds = steps colors.red [(from 1 colors.green)];
      } [
        {
          legendFormat = "up {{instance}}";
          expr = ''up{job="node"}'';
        }
      ])
    (blocks "HP, or memory left" (size 16 4 8 15) {
        unit = "percent";
        decimals = 0;
        min = 0;
        max = 100;
        thresholds = steps colors.red [(from 10 colors.yellow) (from 30 colors.green)];
      } [
        {expr = "sort(100 * node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)";}
      ])

    (graph "Processor" (size 0 19 8 10) "percent" [
      {expr = ''100 - 100 * avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m]))'';}
    ])
    (blocks "Fullest disks" (size 8 19 8 10) fullness [
      {
        legendFormat = "{{instance}} {{mountpoint}}";
        expr = ''
          topk(6, 100 - 100 * node_filesystem_avail_bytes{fstype="ext4", mountpoint!="/nix/store"}
            / node_filesystem_size_bytes)
        '';
      }
    ])
    (list "What's wrong" (size 16 19 8 10) "Nothing, all good" [
        {
          label = "alertname";
          title = "Problem";
        }
        {
          label = "where";
          title = "Where";
        }
        {
          label = "what";
          title = "What";
        }
      ]
      # A security hole names its host separately, as lavender is the one that finds it.
      ''
        max by (alertname, where, what) (
          label_join(
            label_replace(
              label_replace(ALERTS{alertstate="firing"}, "where", "$1", "instance", "(.*)"),
              "where", "$1", "host", "(.+)"
            ),
            "what", " ", "service", "version", "name", "mountpoint"
          )
        )
      '')
  ];
}
