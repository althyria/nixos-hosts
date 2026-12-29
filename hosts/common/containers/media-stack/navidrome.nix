{...}: {
  # Docker would create this as root, and Navidrome couldn't write to it.
  systemd.tmpfiles.rules = ["d /srv/containers/navidrome 0755 1000 100 -"];

  virtualisation.oci-containers.containers = {
    navidrome = {
      autoStart = true;
      image = "navidrome/navidrome:0.66.0";
      user = "1000:100";
      ports = [
        "4533:4533/tcp"
      ];
      volumes = [
        # Media library
        "/srv/multimedia/library/music:/music:ro"
        # Container data
        "/srv/containers/navidrome:/data:rw"
      ];
      extraOptions = [
        "--network=media-stack"
      ];
    };
  };
}
