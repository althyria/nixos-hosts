{...}: {
  # Configure our routers.
  services.traefik.dynamicConfigOptions.http.routers = {
    dashboard = {
      rule = "Host(`traefik.althyria.dev`)";
      entryPoints = [
        "websecure"
      ];
      middlewares = [
        "lan-only" 
      ];
      service = "api@internal";
    };
    # Public facing services
    authelia = {
      rule = "Host(`auth.0x3b.sh`)";
      entryPoints = [
        "websecure"
      ];
      service = "authelia";
    };

    opengist = {
      rule = "Host(`gist.0x3b.sh`)";
      entryPoints = [
        "websecure"
      ];
      service = "opengist";
    };

    forgejo = {
      rule = "Host(`git.0x3b.sh`)";
      entryPoints = [
        "websecure"
      ];
      service = "forgejo";
    };

    # Multimedia stack
    jellyfin = {
      rule = "Host(`jellyfin.althyria.dev`)";
      entryPoints = [
        "websecure"
      ];
      service = "jellyfin";
    };

    navidrome = {
      rule = "Host(`navidrome.althyria.dev`)";
      entryPoints = [
        "websecure"
      ];
      service = "navidrome";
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

    qbittorrent = {
      rule = "Host(`qbittorrent.althyria.dev`)";
      entryPoints = [
        "websecure"
      ];
      service = "qbittorrent";
    };

    # Misc
    opencloud = {
      rule = "Host(`bin.0x3b.sh`)";
      entryPoints = [
        "websecure"
      ];
      service = "opencloud";
    };

    immich = {
      rule = "Host(`img.0x3b.sh`)";
      entryPoints = [
        "websecure"
      ];
      service = "immich";
    };

    vaultwarden = {
      rule = "Host(`vault.0x3b.sh`)";
      entryPoints = [
        "websecure"
      ];
      service = "vaultwarden";
    };
  };
}
