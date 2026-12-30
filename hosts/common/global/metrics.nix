{lib, ...}: {
  # Lets our monitoring see how each host is doing, down to the state of every unit.
  services.prometheus.exporters.node = {
    enable = true;
    enabledCollectors = ["systemd"];
    openFirewall = lib.mkDefault true;
  };
}
