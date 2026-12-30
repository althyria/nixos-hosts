# One host up close, chosen at the top or by clicking it on the map of Kanto.
{panels, ...}:
with panels; {
  title = "Host";

  templating.list = [
    {
      name = "host";
      label = "Host";
      type = "query";
      datasource = {
        type = "prometheus";
        uid = "prometheus";
      };
      query = ''label_values(up{job="node"}, instance)'';
      refresh = 1; # When the dashboard opens
      sort = 1;
      current = {
        text = "celadon";
        value = "celadon";
      };
    }
  ];

  panels = [
    (panel "text" "" (size 0 0 4 8) {
      options = {
        mode = "html";
        content = ''
          <div style="text-align: center">
            <img src="/public/lab/''${host}.gif" width="152">
            <h2>''${host}</h2>
          </div>
        '';
      };
    } [])
    (number "Running for" 5 4 {
      unit = "s";
      decimals = 1;
      noValue = "Down";
      thresholds = steps colors.blue [];
    } ''time() - node_boot_time_seconds{instance="$host"}'')
    (number "Memory left" 5 9 {
        unit = "percent";
        thresholds = steps colors.red [(from 10 colors.yellow) (from 30 colors.green)];
      } ''
        100 * node_memory_MemAvailable_bytes{instance="$host"} / node_memory_MemTotal_bytes
      '')
    (number "Failed units" 5 14 {thresholds = steps colors.green [(from 1 colors.red)];} ''
      sum(node_systemd_unit_state{instance="$host", state="failed"})
    '')
    (number "Last backup" 5 19 {
        unit = "s";
        decimals = 1;
        noValue = "None";
        thresholds = steps colors.green [
          (from (26 * 3600) colors.orange)
          (from (36 * 3600) colors.red)
        ];
      } ''
        time() - (
          node_systemd_timer_last_trigger_seconds{instance="$host", name="borgmatic.timer"} > 0
        )
      '')
    (blocks "Disks" (size 4 4 20 4) fullness [
      {
        legendFormat = "{{mountpoint}}";
        expr = ''
          100 - 100 * node_filesystem_avail_bytes{
            instance="$host", fstype=~"ext4|vfat", mountpoint!="/nix/store"
          } / node_filesystem_size_bytes
        '';
      }
    ])

    (graph "Processor" (size 0 8 8 8) "percent" [
      {
        legendFormat = "Used";
        expr = ''
          100 - 100 * avg(rate(node_cpu_seconds_total{instance="$host", mode="idle"}[5m]))
        '';
      }
    ])
    (graph "Memory" (size 8 8 8 8) "bytes" [
      {
        legendFormat = "Used";
        color = colors.yellow;
        expr = ''
          node_memory_MemTotal_bytes{instance="$host"} - node_memory_MemAvailable_bytes
        '';
      }
    ])
    (graph "Network" (size 16 8 8 8) "Bps" [
      {
        legendFormat = "Down";
        color = colors.blue;
        expr = ''
          sum(rate(node_network_receive_bytes_total{instance="$host", device=~"e.*|wlan0"}[5m]))
        '';
      }
      {
        legendFormat = "Up";
        color = colors.purple;
        expr = ''
          sum(rate(node_network_transmit_bytes_total{instance="$host", device=~"e.*|wlan0"}[5m]))
        '';
      }
    ])

    (panel "logs" "Errors" (size 0 16 16 12) {
        datasource = {
          type = "loki";
          uid = "loki";
        };
        options = {
          showTime = true;
          wrapLogMessage = true;
          enableLogDetails = true;
          sortOrder = "Descending";
        };
      } [
        {
          queryType = "range";
          instant = false;
          # Some containers write everything as an error, even when it says it's not.
          expr = ''{host="$host", level=~"emerg|alert|crit|error"} !~ `\b(DEBUG|INFO|info:)`'';
        }
      ])
    (list "What runs here" (size 16 16 8 12) "Nothing we follow the versions of" [
        {
          label = "service";
          title = "Service";
        }
        {
          label = "version";
          title = "Version";
        }
      ]
      ''max by (service, version) (service_version_info{instance="$host"})'')
  ];
}
