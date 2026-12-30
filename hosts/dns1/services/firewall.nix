{...}: {
  # Open ports per interface so the lab never leaks services onto the house LAN.
  networking.firewall = {
    enable = true;
    # Loose, as lab traffic is routed back out over wlan0.
    checkReversePath = "loose";
    interfaces = {
      # House LAN: ssh, DNS and the WireGuard endpoint.
      wlan0 = {
        allowedTCPPorts = [22 53];
        allowedUDPPorts = [53 51820];
      };
      # Lab LAN: ssh, DNS, the Pi-hole UI, metrics and DHCP.
      eth0 = {
        allowedTCPPorts = [22 53 80 9100];
        allowedUDPPorts = [53 67];
      };
      # VPN peers: ssh, DNS and the Pi-hole UI.
      wg0 = {
        allowedTCPPorts = [22 53 80];
        allowedUDPPorts = [53];
      };
    };
  };

  # These are opened per interface above, not globally.
  services.openssh.openFirewall = false;
  services.prometheus.exporters.node.openFirewall = false;
}
