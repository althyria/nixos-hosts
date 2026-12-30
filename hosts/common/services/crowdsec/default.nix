{
  config,
  hostname,
  inputs,
  lab,
  ...
}: let
  apiPort = 8080;
in {
  # The hub: it keeps every ban and tells Traefik. Hosts that see attackers in their own logs run
  # a CrowdSec too, and report to this one.
  imports = [inputs.crowdsec.nixosModules.crowdsec];

  services.crowdsec = {
    enable = true;
    name = hostname;
    enrollKeyFile = config.age.secrets.crowdsec-enroll-key.path;
    bouncers.traefik-bouncer = config.age.secrets.crowdsec-bouncer-key.path;

    machines.route5 = config.age.secrets.crowdsec-route5-password.path;
    settings.api.server.listen_uri = "0.0.0.0:${toString apiPort}";

    hub = {
      collections = [
        "LePresidente/authelia"
        "crowdsecurity/appsec-generic-rules"
        "crowdsecurity/appsec-virtual-patching"
        "crowdsecurity/base-http-scenarios"
        "crowdsecurity/http-cve"
        "crowdsecurity/traefik"
      ];
      # Every log line needs these two to reach a scenario, but no collection pulls them in.
      parsers = [
        "crowdsecurity/dateparse-enrich"
        "crowdsecurity/syslog-logs"
      ];
    };

    acquisitions = [
      {
        filenames = ["/var/log/traefik/access.log"];
        labels.type = "traefik";
      }
      {
        source = "journalctl";
        journalctl_filter = ["_SYSTEMD_UNIT=authelia-main.service"];
        labels.type = "syslog";
      }
      # Traefik's plugin shows us each request before it reaches a site.
      {
        source = "appsec";
        name = "appsec";
        listen_addr = "127.0.0.1:7422";
        appsec_config = "crowdsecurity/appsec-default";
        labels.type = "appsec";
      }
    ];
  };

  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s ${lab.hosts.route5} --dport ${toString apiPort} \
      -j nixos-fw-accept
  '';
}
