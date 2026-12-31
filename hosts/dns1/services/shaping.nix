{lab, ...}: {
  # Our WiFi manages about 90 Mbit/s on 5 GHz, and sometimes 74. A download that fills it makes
  # everything else wait in the Asus, and Jellyfin stutters. So we stay below that. The queue is
  # then here, where CAKE shares it fairly and lets the rest go first. Downloads lose some speed.
  #
  # Everything that leaves eth0 came in over WiFi, except for the little that dns1 sends itself.
  systemd.network.networks."20-lan".cakeConfig = {
    Bandwidth = "65M";
    PriorityQueueingPreset = "diffserv4"; # Knows a class for what may wait
  };

  # Torrents may wait. They still get all of it while nobody else needs it. Peers either connect to
  # our port, or qBittorrent connects to theirs, which can be any. Everything else that celadon
  # fetches comes from web servers or DNS, so we take the rest for torrents.
  networking.nftables.tables.lab-shaping = {
    family = "ip";
    content = ''
      chain forward {
        type filter hook forward priority mangle; policy accept;
        iifname != "wlan0" accept
        ip daddr != ${lab.hosts.celadon} accept
        meta l4proto { tcp, udp } th dport 32372 ip dscp set cs1
        ct direction reply meta l4proto { tcp, udp } th sport != { 53, 80, 443 } ip dscp set cs1
      }
    '';
  };
}
