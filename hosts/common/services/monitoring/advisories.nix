{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (config.services) prometheus;
  directory = "/var/lib/advisories";
in {
  # Looks for security holes in what every host runs, see hosts/common/global/versions.nix.
  systemd.services.advisories = {
    description = "Look for security holes in the versions we run";
    wants = ["network-online.target"];
    after = ["network-online.target" "prometheus.service"];

    # A failed check keeps yesterday's results, and our monitoring tells us that it failed.
    script = ''
      ${lib.getExe pkgs.python3} ${./advisories.py} \
        http://127.0.0.1:${toString prometheus.port} > ${directory}/new
      mv ${directory}/new ${directory}/advisories.prom
    '';

    serviceConfig = {
      Type = "oneshot";
      User = "advisories";
      StateDirectory = "advisories";
      ProtectSystem = "strict";
      ProtectHome = true;
      PrivateTmp = true;
      NoNewPrivileges = true;
    };
  };

  systemd.timers.advisories = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "08:00"; # In time for our morning coffee
      Persistent = true;
    };
  };

  users.users.advisories = {
    isSystemUser = true;
    group = "advisories";
  };
  users.groups.advisories = {};

  services.prometheus.exporters.node.extraFlags = ["--collector.textfile.directory=${directory}"];
}
