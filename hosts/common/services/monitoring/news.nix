{
  config,
  lib,
  pkgs,
  ...
}: {
  # A few security stories worth reading over coffee, next to the holes in what we run ourselves.
  systemd.services.security-news = {
    description = "Post security news to Discord";
    wants = ["network-online.target"];
    after = ["network-online.target"];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${lib.getExe pkgs.python3} ${./news.py} %d/webhook %S/security-news/posted";
      LoadCredential = ["webhook:${config.age.secrets.security-webhook.path}"];
      StateDirectory = "security-news";
      DynamicUser = true;
      ProtectHome = true;
      NoNewPrivileges = true;
    };
  };

  systemd.timers.security-news = {
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "08:00";
      Persistent = true;
    };
  };
}
