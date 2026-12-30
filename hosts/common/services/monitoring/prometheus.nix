{
  config,
  lab,
  lib,
  ...
}: let
  sites = import ../traefik/sites.nix;

  # Kanto is Proxmox, so it doesn't run our exporter.
  hosts = lib.attrNames (removeAttrs lab.hosts ["kanto"]);

  local = port: "127.0.0.1:${toString port}";
  blackbox = config.services.prometheus.exporters.blackbox;
in {
  services.prometheus = {
    enable = true;
    listenAddress = "127.0.0.1"; # It has no login, Grafana asks it for us
    retentionTime = "90d";
    globalConfig = {
      scrape_interval = "30s";
      evaluation_interval = "30s";
    };

    scrapeConfigs = [
      {
        job_name = "node";
        static_configs =
          map (host: {
            targets = ["${host}.home.arpa:9100"];
            labels.instance = host;
          })
          hosts;
      }
      {
        job_name = "tarpit";
        static_configs = [
          {
            targets = ["route5.home.arpa:2112"];
            labels.instance = "route5";
          }
        ];
      }
      {
        # Opens every site through Traefik, like a browser would.
        job_name = "sites";
        metrics_path = "/probe";
        params.module = ["site"];
        static_configs =
          lib.mapAttrsToList (name: site: {
            targets = ["https://${site.domain}"];
            labels.instance = name;
          })
          sites;
        relabel_configs = [
          {
            source_labels = ["__address__"];
            target_label = "__param_target";
          }
          {
            target_label = "__address__";
            replacement = local blackbox.port;
          }
        ];
      }
    ];

    exporters.blackbox = {
      enable = true;
      listenAddress = "127.0.0.1";
      configFile = (builtins.toFile "blackbox.yml") (builtins.toJSON {
        modules.site = {
          prober = "http";
          timeout = "10s";
          http = {
            preferred_ip_protocol = "ip4";
            fail_if_not_ssl = true;
          };
        };
        modules.ping = {
          prober = "icmp";
          timeout = "5s";
          icmp.preferred_ip_protocol = "ip4";
        };
      });
    };
  };

  # The public address would lead through the house router and back.
  networking.hosts.${lab.hosts.vermilion} = lib.mapAttrsToList (_: site: site.domain) sites;
}
