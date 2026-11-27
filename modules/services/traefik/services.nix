{...}: {
  # Configure our services.
  services.traefik.dynamicConfigOptions.http.services = {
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
