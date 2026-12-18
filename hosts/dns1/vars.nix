# Shared values for dns1, imported by the modules that need them.
rec {
  # One place for addresses: feeds Pi-hole local DNS and the firewall rules,
  # so moving a host is a one-line change.
  lab = {
    gateway = "10.42.0.1"; # Pi on eth0: gateway, Pi-hole DNS + DHCP
    house = "192.168.50.2"; # Pi on wlan0 (house LAN, static)
    houseGateway = "192.168.50.1"; # the Asus
    traefik = "10.42.0.20"; # vermilion

    # Pi-hole answers these as <name> and <name>.home.arpa
    hosts = {
      dns1 = "10.42.0.1";
      kanto = "10.42.0.11";
      vermilion = "10.42.0.20";
      celadon = "10.42.0.21";
      saffron = "10.42.0.22";
      route1 = "10.42.0.40";
      route2 = "10.42.0.41";
      route3 = "10.42.0.42";
    };
  };

  wifiSsid = "ASUS_78"; # iwd names the credential file after the SSID

  # WireGuard: the Pi is .1, each peer gets one fixed address. A peer's ip is
  # both the only source we accept from it and the only route we send to it.
  #
  # Adding a peer:
  #   1. on the device: wg genkey | tee priv | wg pubkey, add the pubkey here
  #   2. wg genpsk, encrypt it to secrets/wg-psk-<name>.age
  #   3. client config: Endpoint = <house public IP>:51820, DNS = 10.42.0.1,
  #      AllowedIPs = 10.42.0.0/24, 10.161.158.0/24 (or 0.0.0.0/0 for full tunnel),
  #      PersistentKeepalive = 25
  wgSubnet = "10.161.158";
  wgPeers = {
    # phone = { ip = "${wgSubnet}.3"; publicKey = "CHANGEME"; };
    # laptop = { ip = "${wgSubnet}.4"; publicKey = "CHANGEME"; };
  };
}
