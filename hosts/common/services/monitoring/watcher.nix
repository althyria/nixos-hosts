{
  config,
  lib,
  pkgs,
  ...
}: let
  inherit (config.services) prometheus;
in {
  # We can't tell anyone when kanto or our internet is down. So an outside service expects to hear
  # from us, and tells Discord when it doesn't.
  systemd.services.watcher = {
    description = "Tell the outside that our monitoring still works";
    wants = ["network-online.target"];
    after = ["network-online.target" "prometheus.service" "alertmanager.service"];

    # Stays silent if we couldn't send alerts anyway. The address is a secret, as anyone who has it
    # can pretend that we're fine, so curl reads it from a file.
    script = ''
      curl="${lib.getExe pkgs.curl} --fail --silent --show-error --output /dev/null --max-time 10"
      $curl http://127.0.0.1:${toString prometheus.port}/-/healthy
      $curl http://127.0.0.1:${toString prometheus.alertmanager.port}/-/healthy
      $curl --retry 3 --config "$CREDENTIALS_DIRECTORY/url"
    '';

    serviceConfig = {
      Type = "oneshot";
      LoadCredential = ["url:${config.age.secrets.watcher-url.path}"];
      DynamicUser = true;
      ProtectHome = true;
      NoNewPrivileges = true;
    };
  };

  systemd.timers.watcher = {
    wantedBy = ["timers.target"];
    timerConfig.OnCalendar = "*:0/5";
  };
}
