{...}: {
  # Docker would create these as root, and qBittorrent couldn't write to the seedbox.
  systemd.tmpfiles.rules = [
    "d /srv/multimedia/seedbox 0755 1000 100 -"
    "d /srv/containers/qbittorrent 0755 1000 100 -"
  ];

  virtualisation.oci-containers.containers = {
    qbittorrent = {
      autoStart = true;
      image = "ghcr.io/hotio/qbittorrent:release-5.3.2";
      ports = [
        "8487:8080/tcp" # WebUI
        "32372:32372/tcp" # Peer connections
        "32372:32372/udp" # Peer connections over uTP, and DHT
      ];
      volumes = [
        # Same path as in the *arr containers, so they can find and hardlink downloads
        "/srv/multimedia/seedbox:/data/seedbox:rw"
        # Container data
        "/srv/containers/qbittorrent:/config:rw"
      ];
      environment = {
        PUID = "1000";
        PGID = "100";
      };
      extraOptions = [
        "--network=media-stack"
      ];
    };
  };
}
