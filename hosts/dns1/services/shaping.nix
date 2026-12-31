{lab, ...}: {
  # Our WiFi manages almost 60 Mbit/s. A download that fills it makes everything else wait for more
  # than a second in the Asus, and Jellyfin stutters. So we stay below that. The queue is then here,
  # where CAKE shares it fairly and lets the rest go first. It costs downloads some speed.
  #
  # Everything that leaves eth0 came in over WiFi, except for the little that dns1 sends itself.
  systemd.network.networks."20-lan".cakeConfig = {
    Bandwidth = "40M";
    PriorityQueueingPreset = "diffserv4"; # Knows a class for what may wait
  };

  # Torrents may wait. They still get all of it while nobody else needs it.
  networking.nftables.tables.lab-shaping = {
    family = "ip";
    content = ''
      chain forward {
        type filter hook forward priority mangle; policy accept;
        ip daddr ${lab.hosts.celadon} meta l4proto { tcp, udp } th dport 32372 ip dscp set cs1
      }
    '';
  };
}
