{...}: {
  virtualisation.oci-containers.containers = {
    sonarr = {
      autoStart = true;
      image = "ghcr.io/hotio/sonarr:release-4.0.17.2952";
      ports = [
        "8989:8989/tcp"
      ];
      volumes = [
        # Media library
        # rslave, so a late or restarted seedbox mount shows up in the container
        "/srv/multimedia:/data:rw,rslave"
        # Container data
        "/srv/containers/sonarr:/config:rw"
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
