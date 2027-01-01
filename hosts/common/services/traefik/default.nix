{
  config,
  lib,
  pkgs,
  ...
}: let
  # Blocks requests from IPs that CrowdSec has flagged.
  crowdsecBouncer = "github.com/maxlerebourg/crowdsec-bouncer-traefik-plugin";

  # Traefik only finds local plugins in this folder, below where it runs.
  plugins = pkgs.linkFarm "traefik-plugins" {
    "plugins-local/src/${crowdsecBouncer}" = pkgs.fetchFromGitHub {
      owner = "maxlerebourg";
      repo = "crowdsec-bouncer-traefik-plugin";
      tag = "v1.8.2";
      hash = "sha256-eAfekCgUfh6titLvnrYwXi4nBuCLXyrAa2gdrixHE/E=";
    };
  };
in {
  imports = [
    ./games.nix
    ./middlewares.nix
    ./routers.nix
  ];

  # Reverse proxy in front of everything we serve.
  services.traefik = {
    enable = true;
    dataDir = "/var/lib/traefik";
    environmentFiles = [
      config.age.secrets.traefik-env.path
    ];

    # Read once at startup, so a change here restarts Traefik.
    staticConfigOptions = {
      api = {
        # Serve the dashboard through our own router in routers.nix, not on an open port.
        insecure = false;
        dashboard = true;
      };

      # Traefik's own messages, not the requests.
      log = {
        filePath = "/var/log/traefik/traefik.log";
        level = "ERROR";
      };

      # Every request, read by CrowdSec to spot attacks.
      accessLog = {
        filePath = "/var/log/traefik/access.log";
        format = "json";
        filters.statusCodes = [
          "200-299" # Successful requests
          "400-599" # Failed requests
        ];
        # Write every line right away, so CrowdSec sees it in time.
        bufferingSize = "0";
        fields.headers = {
          defaultMode = "drop"; # May hold secrets, like cookies
          names.User-Agent = "keep"; # Gives away many bots
        };
      };

      # Fetched when we build. If Traefik fetched it at every start, as it normally does, one failed
      # download would close every public site.
      experimental.localPlugins.crowdsec-bouncer.moduleName = crowdsecBouncer;

      entryPoints = {
        web = {
          address = ":80";
          # HTTP only exists to send everyone to HTTPS.
          http.redirections.entryPoint = {
            to = "websecure";
            scheme = "https";
          };
        };

        websecure = {
          address = ":443";

          # For every site, on top of who may enter.
          http.middlewares = ["security-headers@file"];

          # Wildcard certificates, so new services need no certificate of their own.
          http.tls = {
            certResolver = "lets-encrypt";
            domains = [
              {
                main = "althyria.dev";
                sans = ["*.althyria.dev"];
              }
              {
                main = "0x3b.sh";
                sans = ["*.0x3b.sh"];
              }
            ];
          };
        };
      };

      certificatesResolvers = {
        lets-encrypt.acme = {
          email = "ff@0x3b.sh";
          storage = "/var/lib/traefik/acme.json";
          caServer = "https://acme-v02.api.letsencrypt.org/directory";
          # Wildcard certificates only work with a DNS challenge.
          dnsChallenge = {
            provider = "porkbun";
            resolvers = [
              "1.1.1.1:53"
              "8.8.8.8:53"
            ];
          };
        };
      };
    };
  };

  networking.firewall.allowedTCPPorts = [80 443];

  # CrowdSec reads the access log, so it must be able to enter the folder.
  systemd.services.traefik.serviceConfig = {
    User = "traefik";
    Group = "traefik";
    LogsDirectory = "traefik";
    LogsDirectoryMode = "0755";
    WorkingDirectory = lib.mkForce plugins;
  };

  # The access log grows with every request, so keep two weeks of it.
  services.logrotate.settings.traefik = {
    files = "/var/log/traefik/*.log";
    su = "traefik traefik";
    frequency = "daily";
    rotate = 14;
    compress = true;
    # CrowdSec may still be reading the newest one.
    delaycompress = true;
    missingok = true;
    notifempty = true;
    # Traefik opens new files on this signal, and creates them itself.
    create = false;
    sharedscripts = true;
    postrotate = "systemctl kill --signal=USR1 --kill-whom=main traefik.service";
  };
}
