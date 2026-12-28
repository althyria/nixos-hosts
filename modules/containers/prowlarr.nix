{...}: {
  # Create the data folder as our user, not as root.
  systemd.tmpfiles.rules = ["d /srv/containers/prowlarr 0755 1000 100 -"];

  virtualisation.oci-containers.containers = {
    prowlarr = {
      autoStart = true;
      image = "ghcr.io/hotio/prowlarr:release-3.2.1.5871";
      ports = [
        "9696:9696/tcp"
      ];
      volumes = [
        "/srv/containers/prowlarr:/config:rw"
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
