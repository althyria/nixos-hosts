{...}: {
  # Open ports per interface so the lab never leaks services onto the house LAN.
  networking.firewall = {
    enable = true;
    # Loose, as lab traffic is routed back out to the house.
    checkReversePath = "loose";
    interfaces = {
      # House LAN: ssh, DNS and the WireGuard endpoint.
      house = {
        allowedTCPPorts = [22 53];
        allowedUDPPorts = [53 51820];
      };
      # Lab LAN: ssh, DNS and metrics.
      lab = {
        allowedTCPPorts = [22 53 9100];
        allowedUDPPorts = [53];
      };
      # VPN peers: ssh and DNS.
      wg0 = {
        allowedTCPPorts = [22 53];
        allowedUDPPorts = [53];
      };
    };
  };

  # These are opened per interface above, not globally.
  services.openssh.openFirewall = false;
  services.prometheus.exporters.node.openFirewall = false;
}
