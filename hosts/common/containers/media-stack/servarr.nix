{lib, ...}: let
  # The *arrs, Bazarr and Seerr share an image and settings, and only differ in these.
  apps = {
    bazarr = {
      version = "1.6.3";
      port = 6767;
      library = true; # Puts subtitles next to our films and series
    };
    lidarr = {
      version = "3.1.6.5079";
      port = 8686;
      library = true;
    };
    prowlarr = {
      version = "3.2.1.5871";
      port = 9696;
      library = false; # Only searches, never touches our files
    };
    radarr = {
      version = "7.1.2.11103";
      port = 7878;
      library = true;
    };
    seerr = {
      version = "3.5.2";
      port = 5055;
      library = false; # Only passes requests on to Radarr and Sonarr
    };
    sonarr = {
      version = "4.0.20.3014";
      port = 8989;
      library = true;
    };
  };

  mkContainer = name: app: {
    autoStart = true;
    image = "ghcr.io/hotio/${name}:release-${app.version}";
    ports = ["${toString app.port}:${toString app.port}/tcp"];
    volumes =
      lib.optional app.library "/srv/multimedia:/data:rw"
      ++ ["/srv/containers/${name}:/config:rw"];
    environment = {
      PUID = "1000";
      PGID = "100";
    };
    extraOptions = ["--network=media-stack"];
  };
in {
  # Create the data folders as our user, not as root.
  systemd.tmpfiles.rules =
    map (name: "d /srv/containers/${name} 0755 1000 100 -") (lib.attrNames apps);

  virtualisation.oci-containers.containers = lib.mapAttrs mkContainer apps;
}
