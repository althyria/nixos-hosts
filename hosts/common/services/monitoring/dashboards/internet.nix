# Tells apart dns1, our provider and our own sites when something feels slow.
{panels, ...}:
with panels; {
  title = "Internet";

  panels = [
    (number "Router" 6 0 latency (ping "router"))
    (number "Internet" 6 6 latency (ping "internet"))
    (number "Pings answered today" 6 12 {
      unit = "percentunit";
      decimals = 1;
      thresholds = steps colors.red [(from 0.9 colors.orange) (from 0.99 colors.green)];
    } ''avg_over_time(probe_success{instance="internet"}[24h])'')
    (number "Sites down" 6 18 {thresholds = steps colors.green [(from 1 colors.red)];} ''
      count(probe_success{job="sites"} == 0) or vector(0)
    '')

    (graph "Pings" (size 0 4 12 11) "s" [
      {
        color = colors.yellow;
        expr = ''probe_icmp_duration_seconds{instance="router", phase="rtt"}'';
      }
      {
        color = colors.blue;
        expr = ''probe_icmp_duration_seconds{instance="internet", phase="rtt"}'';
      }
    ])
    (graph "Everything through dns1" (size 12 4 12 11) "Bps" [
      {
        legendFormat = "Down";
        color = colors.blue;
        expr = ''rate(node_network_receive_bytes_total{instance="dns1", device=~"house|wlan0"}[5m])'';
      }
      {
        legendFormat = "Up";
        color = colors.purple;
        expr = ''rate(node_network_transmit_bytes_total{instance="dns1", device=~"house|wlan0"}[5m])'';
      }
    ])

    (graph "How long our sites take" (size 0 15 12 13) "s" [
      {expr = ''probe_duration_seconds{job="sites"}'';}
    ])
    (blocks "Certificates left" (size 12 15 12 13) {
        unit = "s";
        decimals = 0;
        min = 0;
        max = 90 * 86400;
        thresholds = steps colors.red [
          (from (14 * 86400) colors.orange)
          (from (21 * 86400) colors.green)
        ];
      } [
        {expr = ''sort(probe_ssl_earliest_cert_expiry{job="sites"} - time())'';}
      ])
  ];
}
