# Our dashboard, as Grafana's JSON. On a phone its panels stack below each other.
{lib}: let
  colors = import ./gruvbox.nix;
  map' = import ./map.nix {inherit colors lib;};

  size = x: y: w: h: {inherit x y w h;};

  panel = type: title: gridPos: settings: queries:
    lib.recursiveUpdate {
      inherit type title gridPos;
      transparent = true;
      datasource = {
        type = "prometheus";
        uid = "prometheus";
      };
      targets =
        lib.imap0 (i: query:
          {
            refId = "Q${toString i}";
            legendFormat = "{{instance}}";
            instant = type != "timeseries";
          }
          // query)
        queries;
      fieldConfig.overrides = [];
    }
    settings;

  # The first color until the first value, then each color from its value on.
  steps = first: others: {
    mode = "absolute";
    steps =
      [
        {
          color = first;
          value = null;
        }
      ]
      ++ others;
  };
  from = value: color: {inherit value color;};

  number = title: x: defaults: expr:
    panel "stat" title (size x 0 4 4) {
      options = {
        colorMode = "value";
        graphMode = "none";
        textMode = "value";
        justifyMode = "center";
      };
      fieldConfig.defaults = {decimals = 0;} // defaults;
    } [{inherit expr;}];

  # Bars made of blocks, like the health of a Pokémon.
  blocks = title: gridPos: defaults:
    panel "bargauge" title gridPos {
      options = {
        displayMode = "lcd";
        orientation = "horizontal";
        valueMode = "color";
        reduceOptions.calcs = ["lastNotNull"];
      };
      fieldConfig = {inherit defaults;};
    };
in {
  uid = "lab";
  title = "Kanto";
  timezone = "browser";
  refresh = "1m";
  schemaVersion = 39;
  time = {
    from = "now-24h";
    to = "now";
  };

  panels = [
    # Our alerts already cover hosts, sites, units, disks, backups and security holes.
    (number "Problems" 0 {thresholds = steps colors.green [(from 1 colors.red)];}
      ''count(ALERTS{alertstate="firing"}) or vector(0)'')
    (number "Internet" 4 {
        unit = "s";
        noValue = "Down";
        thresholds = steps colors.red [(from 0 colors.green) (from 0.1 colors.orange)];
      } ''
        probe_icmp_duration_seconds{instance="internet", phase="rtt"}
          and on (instance) probe_success{job="internet"} == 1
      '')
    (number "Watching now" 8 {
        noValue = "?";
        thresholds = steps colors.blue [];
      }
      ''sum(jellyfin_stream_playing) or 0 * sum(up{job="jellyfin"} == 1)'')
    (number "Oldest backup" 12 {
        unit = "s";
        decimals = 1;
        thresholds = steps colors.green [
          (from (26 * 3600) colors.orange)
          (from (36 * 3600) colors.red)
        ];
      }
      ''max(time() - (node_systemd_timer_last_trigger_seconds{name="borgmatic.timer"} > 0))'')
    (number "Bots caught today" 16 {thresholds = steps colors.purple [];}
      "sum(increase(endlessh_client_open_count_total[24h]))")
    (number "Time they wasted" 20 {
      unit = "s";
      thresholds = steps colors.purple [];
    } "sum(increase(endlessh_trapped_time_seconds_total[24h]))")

    (panel "canvas" "" (size 0 4 16 15) {
        options = {
          inlineEditing = false;
          panZoom = false;
          zoomToContent = false;
          inherit (map') root;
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

    (panel "timeseries" "Processor" (size 0 19 8 10) {
        options = {
          legend.showLegend = false;
          tooltip = {
            mode = "multi";
            sort = "desc";
          };
        };
        fieldConfig.defaults = {
          unit = "percent";
          decimals = 0;
          min = 0;
          color = {
            mode = "fixed";
            fixedColor = colors.aqua;
          };
          custom = {
            lineInterpolation = "smooth";
            showPoints = "never";
            axisGridShow = false;
          };
        };
      } [
        {expr = ''100 - 100 * avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m]))'';}
      ])
    (blocks "Fullest disks" (size 8 19 8 10) {
        unit = "percent";
        decimals = 0;
        min = 0;
        max = 100;
        thresholds = steps colors.aqua [(from 80 colors.orange) (from 90 colors.red)];
      } [
        {
          legendFormat = "{{instance}} {{mountpoint}}";
          expr = ''
            topk(6, 100 - 100 * node_filesystem_avail_bytes{fstype="ext4", mountpoint!="/nix/store"}
              / node_filesystem_size_bytes)
          '';
        }
      ])
    (panel "geomap" "Where the bots come from" (size 16 19 8 10) {
        options = {
          view = {
            id = "zero";
            lat = 25;
            lon = 10;
            zoom = 0.6;
          };
          controls = {
            showZoom = false;
            mouseWheelZoom = false;
            showAttribution = false;
          };
          # The usual background comes from an outside server, and this one from Grafana itself.
          basemap = {
            type = "geojson";
            name = "World";
            config = {
              src = "public/maps/countries.geojson";
              style = {
                color.fixed = colors.bg3;
                opacity = 1;
                lineWidth = 1;
              };
            };
          };
          layers = [
            {
              type = "markers";
              name = "Bots";
              tooltip = true;
              location = {
                mode = "geohash";
                geohash = "geohash";
              };
              config = {
                showLegend = false;
                style = {
                  color.fixed = colors.orange;
                  opacity = 0.6;
                  size = {
                    field = "Value";
                    min = 5;
                    max = 20;
                  };
                  symbol = {
                    mode = "fixed";
                    fixed = "img/icons/marker/circle.svg";
                  };
                };
              };
            }
          ];
        };
      } [
        {
          format = "table";
          expr = ''count by (geohash, country) (endlessh_client_open_count{geohash!=""})'';
        }
      ])
  ];
}
