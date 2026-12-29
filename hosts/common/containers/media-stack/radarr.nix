{...}: {
  # Create the data folder as our user, not as root.
  systemd.tmpfiles.rules = ["d /srv/containers/radarr 0755 1000 100 -"];

  virtualisation.oci-containers.containers = {
    radarr = {
      autoStart = true;
      image = "ghcr.io/hotio/radarr:release-7.1.2.11103";
      ports = [
        "7878:7878/tcp"
      ];
      volumes = [
        # Media library
        "/srv/multimedia:/data:rw"
        # Container data
        "/srv/containers/radarr:/config:rw"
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
