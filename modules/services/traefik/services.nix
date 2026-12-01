{...}: {
  # Configure our services.
  services.traefik.dynamicConfigOptions.http.services = {
    # Public facing services
    opengist = {
      middlewares = ["crowdsec"];
      loadBalancer.servers = [
        {url = "http://route1.home.arpa:6157";}
      ];
    };

    # Multimedia stack
    jellyfin = {
      middlewares = ["lan-only"];
      loadBalancer.servers = [
        {url = "http://celadon.home.arpa:8096";}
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
  };
}
