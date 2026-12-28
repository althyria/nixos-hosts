{...}: {
  # Create the data folder as our user, not as root.
  systemd.tmpfiles.rules = ["d /srv/containers/lidarr 0755 1000 100 -"];

  virtualisation.oci-containers.containers = {
    lidarr = {
      autoStart = true;
      image = "ghcr.io/hotio/lidarr:release-3.1.6.5079";
      ports = [
        "8686:8686/tcp"
      ];
      volumes = [
        # Media library
        "/srv/multimedia:/data:rw"
        # Container data
        "/srv/containers/lidarr:/config:rw"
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
