# The parts our dashboards are made of.
{lib}: rec {
  colors = import ./gruvbox.nix;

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

  # A plain number, `width` of 24 wide.
  number = title: width: x: defaults: expr:
    panel "stat" title (size x 0 width 4) {
      options = {
        colorMode = "value";
        graphMode = "none";
        textMode = "value";
        justifyMode = "center";
        reduceOptions.calcs = ["lastNotNull"];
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

  # A list with a column for each of these labels, and what to call it.
  list = title: gridPos: empty: columns: expr:
    panel "table" title gridPos {
      fieldConfig.defaults.noValue = empty;
      options.cellHeight = "sm";
      transformations = [
        {
          id = "organize";
          options = {
            excludeByName = {
              Time = true;
              Value = true;
            };
            indexByName = lib.listToAttrs (lib.imap0 (i: column: {
                name = column.label;
                value = i;
              })
              columns);
            renameByName = lib.listToAttrs (map (column: {
                name = column.label;
                value = column.title;
              })
              columns);
          };
        }
      ];
    } [
      {
        inherit expr;
        format = "table";
      }
    ];

  # Lines over time. A query can have its own `color`.
  graph = title: gridPos: unit: queries:
    panel "timeseries" title gridPos {
      options = {
        legend.showLegend = false;
        tooltip = {
          mode = "multi";
          sort = "desc";
        };
      };
      fieldConfig = {
        defaults = {
          inherit unit;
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
        overrides = lib.concatLists (lib.imap0 (i: query:
            lib.optional (query ? color) {
              matcher = {
                id = "byFrameRefID";
                options = "Q${toString i}";
              };
              properties = [
                {
                  id = "color";
                  value = {
                    mode = "fixed";
                    fixedColor = query.color;
                  };
                }
              ];
            })
          queries);
      };
    } (map (query: removeAttrs query ["color"]) queries);

  # The tarpit's bots on a map of the world.
  world = gridPos: zoom:
    panel "geomap" "Where the bots come from" gridPos {
      options = {
        view = {
          id = "zero";
          lat = 32;
          lon = 10;
          inherit zoom;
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
        expr = ''count by (geohash, country) (endlessh_client_open_count{country!="Unknown"})'';
      }
    ];

  # The colors of a percentage that shouldn't get high.
  fullness = {
    unit = "percent";
    decimals = 0;
    min = 0;
    max = 100;
    thresholds = steps colors.aqua [(from 80 colors.orange) (from 90 colors.red)];
  };

  # Milliseconds are fine, a tenth of a second is slow, and nothing means it's down.
  latency = {
    unit = "s";
    noValue = "Down";
    thresholds = steps colors.red [(from 0 colors.green) (from 0.1 colors.orange)];
  };
  ping = instance: ''
    probe_icmp_duration_seconds{instance="${instance}", phase="rtt"}
      and on (instance) probe_success{job="internet"} == 1
  '';
}
