{...}: {
  # Configure our routers.
  services.traefik.dynamicConfigOptions.http.routers = {
    jellyfin = {
      rule = "Host(`jellyfin.althyria.dev`)";
      entryPoints = [
        "websecure"
      ];
      service = "jellyfin";
    };

    sonarr = {
      rule = "Host(`sonarr.althyria.dev`)";
      entryPoints = [
        "websecure"
      ];
      service = "sonarr";
    };

    radarr = {
      rule = "Host(`radarr.althyria.dev`)";
      entryPoints = [
        "websecure"
      ];
      service = "radarr";
    };

    lidarr = {
      rule = "Host(`lidarr.althyria.dev`)";
      entryPoints = [
        "websecure"
      ];
      service = "lidarr";
    };
  };
}
