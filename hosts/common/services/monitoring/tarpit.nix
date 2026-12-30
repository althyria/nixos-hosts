{
  config,
  lib,
  pkgs,
  ...
}: let
  prometheus = "http://127.0.0.1:${toString config.services.prometheus.port}";
in {
  # One message a day, as a message for each bot would be far too many.
  systemd.services.tarpit-summary = {
    description = "Tell Discord how many bots our tarpit caught";
    wants = ["network-online.target"];
    after = ["network-online.target" "prometheus.service"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${lib.getExe pkgs.python3} ${./tarpit.py} ${prometheus} %d/webhook";
      LoadCredential = ["webhook:${config.age.secrets.tarpit-webhook.path}"];
      DynamicUser = true;
      ProtectHome = true;
      NoNewPrivileges = true;
    };
  };

  systemd.timers.tarpit-summary = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "08:00"; # In time for our morning coffee
      Persistent = true;
    };
  };
}
