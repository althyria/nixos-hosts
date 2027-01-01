{lab, ...}: {
  # A full internet connection makes everything wait at our provider, and Jellyfin stutters. So the
  # whole lab together gets a quarter of what it manages, about 420 Mbit/s down and 59 up, and
  # the house has the rest. The queues are then here, where CAKE shares them fairly and torrents go
  # last.
  #
  # CAKE normally shares between hosts as well. With a torrent's hundreds of connections to a single
  # host, that kept the Pi busier than everything else together, so we only share between flows.
  systemd.network.networks = {
    # Downloads. What leaves this port came from outside, except for the little dns1 sends itself.
    "20-lab".cakeConfig = {
      Bandwidth = "100M";
      PriorityQueueingPreset = "diffserv4"; # Knows a class for what may wait
      FlowIsolationMode = "flows";
    };

    # Uploads. This port also sends Jellyfin to our TV, so only what goes to the internet counts.
    # The firewall below puts that in the first of two bands, and the rest passes freely in the
    # second. HTB could do this too, but networkd can't change one that's already running.
    "20-house" = {
      enhancedTransmissionSelectionConfig = {
        Parent = "root";
        Handle = "2";
        Bands = 2;
        StrictBands = 2;
      };
      cakeConfig = {
        Parent = "2:1";
        Bandwidth = "15M";
        PriorityQueueingPreset = "diffserv4";
        FlowIsolationMode = "flows";
      };
    };
  };

  # Torrents may wait. They still get everything while nobody else needs it. Peers either connect to
  # our port, or qBittorrent connects to theirs, which can be any. Everything else that celadon
  # fetches comes from web servers or DNS, so we take the rest for torrents.
  networking.nftables.tables.lab-shaping = {
    family = "ip";
    content = ''
      chain forward {
        type filter hook forward priority mangle; policy accept;
        iifname "house" ip daddr ${lab.hosts.celadon} jump download
        oifname "house" ip daddr != ${lab.subnets.house} jump upload
      }

      chain download {
        meta l4proto { tcp, udp } th dport 32372 ip dscp set cs1
        ct direction reply meta l4proto { tcp, udp } th sport != { 53, 80, 443 } ip dscp set cs1
      }

      chain upload {
        meta priority set 2:1
        ip saddr != ${lab.hosts.celadon} return
        meta l4proto { tcp, udp } th sport 32372 ip dscp set cs1
        ct direction original meta l4proto { tcp, udp } th dport != { 53, 80, 443 } ip dscp set cs1
      }
    '';
  };
}
