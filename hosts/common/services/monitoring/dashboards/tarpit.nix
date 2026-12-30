# The SSH bots stuck on route5.
{panels, ...}:
with panels;
let
  purple = {thresholds = steps colors.purple [];};
  time =
    purple
    // {
      unit = "s";
      decimals = 1;
    };
in {
  title = "Tarpit";

  panels = [
    (number "Stuck right now" 6 0 purple
      "sum(endlessh_client_open_count_total) - sum(endlessh_client_closed_count_total)")
    (number "Caught today" 6 6 purple "sum(increase(endlessh_client_open_count_total[24h]))")
    (number "Time they wasted today" 6 12 time
      "sum(increase(endlessh_trapped_time_seconds_total[24h]))")
    (number "Longest suffering" 6 18 time "max(endlessh_client_trapped_time_seconds)")

    (world (size 0 4 16 19) 1.6)
    (blocks "Top countries" (size 16 4 8 11) (purple // {min = 0;}) [
      {
        legendFormat = "{{country}}";
        expr = ''
          sort_desc(
            topk(6, count by (country) (endlessh_client_open_count{country!="Unknown"}))
          )
        '';
      }
    ])
    (graph "Caught per hour" (size 16 15 8 8) "short" [
      {
        legendFormat = "Bots";
        color = colors.purple;
        expr = "sum(increase(endlessh_client_open_count_total[1h]))";
      }
    ])
  ];
}
