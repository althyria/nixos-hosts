{lib, ...}: let
  sites = import ./sites.nix;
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
        # Only the login itself, so Authelia's other pages stay quick.
        authelia-login = {
          rule = "Host(`${sites.authelia.domain}`) && PathPrefix(`/api/firstfactor`)";
          entryPoints = ["websecure"];
          middlewares = ["login-limit"];
          service = "authelia";
        };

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
