{...}: {
  # Configure our services.
  services.traefik.dynamicConfigOptions.http.services = {
    # Public facing services
    authelia = {
      middlewares = ["crowdsec"];
      loadBalancer.servers = [
        {url = "http://127.0.0.1:9091";}
      ];
    };

    opengist = {
      middlewares = ["crowdsec"];
      loadBalancer.servers = [
        {url = "http://saffron.home.arpa:6157";}
      ];
    };

    forgejo = {
      middlewares = ["crowdsec"];
      loadBalancer.servers = [
        {url = "http://saffron.home.arpa:3000";}
      ];
    };

    # Multimedia stack
    jellyfin = {
      middlewares = ["lan-only"];
      loadBalancer.servers = [
        {url = "http://celadon.home.arpa:8096";}
      ];
    };

    navidrome = {
      middlewares = ["lan-only"];
      loadBalancer.servers = [
        {url = "http://celadon.home.arpa:4533";}
      ];
    };

    sonarr = {
      middlewares = ["lan-only"];
      loadBalancer.servers = [
        {url = "http://celadon.home.arpa:8989";}
      ];
    };

    radarr = {
      middlewares = ["lan-only"];
      loadBalancer.servers = [
        {url = "http://celadon.home.arpa:7878";}
      ];
    };

    lidarr = {
      middlewares = ["lan-only"];
      loadBalancer.servers = [
        {url = "http://celadon.home.arpa:8686";}
      ];
    };

    qbittorrent = {
      middlewares = ["lan-only"];
      loadBalancer.servers = [
        {url = "http://celadon.home.arpa:8487";}
      ];
    };

    # Misc
    opencloud = {
      middlewares = ["lan-only"];
      loadBalancer.servers = [
        {url = "http://route1.home.arpa:9200";}
      ];
    };

    immich = {
      middlewares = ["lan-only"];
      loadBalancer.servers = [
        {url = "http://route2.home.arpa:2283";}
      ];
    };

    vaultwarden = {
      middlewares = ["lan-only"];
      loadBalancer.servers = [
        {url = "http://route3.home.arpa:8222";}
      ];
    };
  };
}
