{...}: {
  virtualisation.oci-containers.containers = {
    radarr = {
      autoStart = true;
      image = "ghcr.io/hotio/radarr:release-6.1.1.10360";
      ports = [
        "7878:7878/tcp"
      ];
      volumes = [
        # Media library
        # rslave, so a late or restarted seedbox mount shows up in the container
        "/srv/multimedia:/data:rw,rslave"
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
