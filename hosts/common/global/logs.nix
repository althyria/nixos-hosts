{
  hostname,
  lab,
  lib,
  ...
}: {
  # Sends our journal to lavender, so we can search every host's logs in Grafana. It remembers where
  # it was, so nothing gets lost while lavender is down.
  services.journald.upload = {
    enable = hostname != "lavender";
    settings.Upload.URL = "http://${lab.hosts.lavender}:19532";
  };

  systemd.services.systemd-journal-upload = lib.mkIf (hostname != "lavender") {
    wants = ["network-online.target"];
    after = ["network-online.target"];
    # It stops when lavender doesn't answer, so keep trying, but calmly.
    startLimitIntervalSec = 0;
    serviceConfig.RestartSec = lib.mkForce "1min";
  };
}
