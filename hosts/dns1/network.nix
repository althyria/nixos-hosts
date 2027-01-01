{lab, ...}: let
  inherit (import ./vars.nix) house;

  # A port of its own on the same cable, with its own MAC address.
  port = name: mac: {
    netdevConfig = {
      Kind = "macvlan";
      Name = name;
      MACAddress = mac;
    };
    macvlanConfig.Mode = "private"; # Only meet in our firewall, never directly
  };
in {
  # The Pi has one network port, and our switch can't do VLANs, so the house and the lab share the
  # cable. Two virtual ports keep them apart, and our firewall sees which one traffic came in on.
  #
  # Only the Asus hands out addresses, as its answers reach both networks, so lab devices set their
  # own. IPv6 stays off on the Asus, as dns1 only does IPv4.
  systemd.network = {
    enable = true;

    # One core handled every packet, and at 180 Mbit/s that kept it fully busy. Everything then
    # waited in front of it, where CAKE can't put anything first.
    links."10-cable" = {
      matchConfig.OriginalName = "eth0";
      linkConfig.ReceivePacketSteeringCPUMask = "all";
    };

    netdevs = {
      "10-house" = port "house" "02:00:c0:a8:32:02";
      "10-lab" = port "lab" "02:00:0a:2a:00:01";
    };

    networks = {
      "10-cable" = {
        matchConfig.Name = "eth0";
        networkConfig = {
          MACVLAN = ["house" "lab"];
          LinkLocalAddressing = "no";
        };
        linkConfig.RequiredForOnline = "no";
      };

      # Uplink to the house LAN, the only route out.
      "20-house" = {
        matchConfig.Name = "house";
        address = ["${house.address}/24"];
        gateway = [house.gateway];
        linkConfig.RequiredForOnline = "routable";
      };

      # The lab LAN. Keep the address up even when the switch is unplugged.
      "20-lab" = {
        matchConfig.Name = "lab";
        address = ["${lab.gateway}/24"];
        networkConfig.ConfigureWithoutCarrier = true;
        linkConfig.RequiredForOnline = "no";
      };
    };
  };

  # Let networkd own all addressing, every interface is static.
  networking = {
    useNetworkd = true;
    useDHCP = false;
    # The Pi 4 NIC would be named end0, which depends on the board.
    usePredictableInterfaceNames = false;
  };

  boot.kernel.sysctl = {
    # Route between the lab, house and VPN.
    "net.ipv4.ip_forward" = 1;

    # Both ports hear every question for an address, and only its owner may answer. Otherwise the
    # house would end up at the lab's port.
    "net.ipv4.conf.all.arp_ignore" = 1;
    "net.ipv4.conf.all.arp_announce" = 2;
  };
}
