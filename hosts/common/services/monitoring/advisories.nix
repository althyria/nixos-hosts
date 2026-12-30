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

    # A failed check keeps the last results, and our monitoring tells us that it failed.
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
      # GitHub answers 60 questions an hour for our whole network. This needs one for each project,
      # and the hosts that deploy themselves need the rest.
      OnCalendar = "hourly";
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
