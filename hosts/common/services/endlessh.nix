{
  config,
  hostname,
  inputs,
  lab,
  pkgs,
  ...
}: let
  metricsPort = 2112;
in {
  imports = [inputs.crowdsec.nixosModules.crowdsec];

  # Pretends to be a slow SSH server, so bots waste their time here. It has no login at all. dns1
  # sends us SSH from the internet.
  services.endlessh-go = {
    enable = true;
    port = 2222; # Our real SSH has 22
    openFirewall = true;

    prometheus = {
      enable = true;
      port = metricsPort;
    };

    extraOptions = [
      # Logs who connects, which it doesn't by default.
      "-v=1"
      # Finds a bot's country without asking an outside service. The data is from DB-IP.com.
      "-geoip_supplier=max-mind-db"
      "-max_mind_db=${pkgs.dbip-city-lite.mmdb}"
      # Every bot has its own metrics, so forget those that are gone.
      "-prometheus_clean_unseen_seconds=86400"
    ];
  };

  # Reports the bots to vermilion, which bans them from our sites too.
  services.crowdsec = {
    enable = true;
    name = hostname;
    remote = {
      url = "http://${lab.hosts.vermilion}:8080";
      passwordFile = config.age.secrets.crowdsec-route5-password.path;
    };
    hub.collections = ["crowdsecurity/endlessh"];
    hub.parsers = ["crowdsecurity/dateparse-enrich" "crowdsecurity/syslog-logs"];
    acquisitions = [
      {
        source = "journalctl";
        journalctl_filter = ["_SYSTEMD_UNIT=endlessh-go.service"];
        labels.type = "endlessh";
      }
    ];
  };

  # A deploy that breaks the tarpit is rolled back.
  services.pull-deploy.healthUrls = ["http://127.0.0.1:${toString metricsPort}/metrics"];

  networking.firewall.allowedTCPPorts = [metricsPort];
}
