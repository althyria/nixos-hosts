# Addresses of our network, passed to every module as `lab`.
rec {
  # dns1 on the lab side: gateway, Pi-hole DNS and DHCP.
  gateway = "10.42.0.1";

  # The first three parts of every WireGuard address.
  wireguardPrefix = "10.161.158";

  subnets = {
    lab = "10.42.0.0/24";
    wireguard = "${wireguardPrefix}.0/24";
    house = "192.168.50.0/24";
  };

  # Pi-hole answers these as <name> and <name>.home.arpa, so moving a host is a one-line change.
  hosts = {
    dns1 = gateway;

    # Kanto, the region's own name is its Proxmox host.
    kanto = "10.42.0.11";
    vermilion = "10.42.0.20";
    celadon = "10.42.0.21";
    saffron = "10.42.0.22";
    lavender = "10.42.0.23";
    cinnabar = "10.42.0.24";
    fuchsia = "10.42.0.25";
    route1 = "10.42.0.40";
    route2 = "10.42.0.41";
    route3 = "10.42.0.42";
    route4 = "10.42.0.43";
    route5 = "10.42.0.44";
    route6 = "10.42.0.45";
    route7 = "10.42.0.46";
  };
}
