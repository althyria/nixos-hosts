{lib, ...}: let
  # Everything we serve. The middleware decides who gets in:
  # crowdsec for public sites, lan-only for the rest.
  sites = {
    # Public
    authelia = {
      domain = "auth.0x3b.sh";
      url = "http://127.0.0.1:9091";
      middleware = "crowdsec";
    };
    forgejo = {
      domain = "git.0x3b.sh";
      url = "http://saffron.home.arpa:3000";
      middleware = "crowdsec";
    };
    opengist = {
      domain = "gist.0x3b.sh";
      url = "http://saffron.home.arpa:6157";
      middleware = "crowdsec";
    };

    # Multimedia
    jellyfin = {
      domain = "jellyfin.althyria.dev";
      url = "http://celadon.home.arpa:8096";
      middleware = "lan-only";
    };
    navidrome = {
      domain = "navidrome.althyria.dev";
      url = "http://celadon.home.arpa:4533";
      middleware = "lan-only";
    };
    sonarr = {
      domain = "sonarr.althyria.dev";
      url = "http://celadon.home.arpa:8989";
      middleware = "lan-only";
    };
    radarr = {
      domain = "radarr.althyria.dev";
      url = "http://celadon.home.arpa:7878";
      middleware = "lan-only";
    };
    lidarr = {
      domain = "lidarr.althyria.dev";
      url = "http://celadon.home.arpa:8686";
      middleware = "lan-only";
    };
    prowlarr = {
      domain = "prowlarr.althyria.dev";
      url = "http://celadon.home.arpa:9696";
      middleware = "lan-only";
    };
    seerr = {
      domain = "seerr.althyria.dev";
      url = "http://celadon.home.arpa:5055";
      middleware = "lan-only";
    };
    qbittorrent = {
      domain = "qbittorrent.althyria.dev";
      url = "http://celadon.home.arpa:8487";
      middleware = "lan-only";
    };

    # Personal
    opencloud = {
      domain = "bin.0x3b.sh";
      url = "http://route1.home.arpa:9200";
      middleware = "lan-only";
    };
    immich = {
      domain = "img.0x3b.sh";
      url = "http://route2.home.arpa:2283";
      middleware = "lan-only";
    };
    vaultwarden = {
      domain = "vault.0x3b.sh";
      url = "http://route3.home.arpa:8222";
      middleware = "lan-only";
    };
  };
in {
  services.traefik.dynamicConfigOptions.http = {
    routers =
      lib.mapAttrs (name: site: {
        rule = "Host(`${site.domain}`)";
        entryPoints = ["websecure"];
        service = name;
      })
      sites
      // {
        # Traefik's own dashboard has no service of ours, so the router limits it to the LAN.
        dashboard = {
          rule = "Host(`traefik.althyria.dev`)";
          entryPoints = ["websecure"];
          middlewares = ["lan-only"];
          service = "api@internal";
        };
      };

    services =
      lib.mapAttrs (_: site: {
        middlewares = [site.middleware];
        loadBalancer.servers = [{inherit (site) url;}];
      })
      sites;
  };
}
