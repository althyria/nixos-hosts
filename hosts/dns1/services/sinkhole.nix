{
  lib,
  lab,
  ...
}: {
  # Pi-hole: ad blocking DNS and DHCP for the lab.
  services.pihole-ftl = {
    enable = true;
    queryLogDeleter.enable = true;
    # Firewall is handled per interface, so no openFirewall* options.

    # Hagezi blocklists, carried over from Pi OS. The NRD/DGA lists live in their own repo.
    lists =
      map (list: {
        url = "https://cdn.jsdelivr.net/gh/hagezi/${list.repo}@latest/adblock/${list.file}";
        type = "block";
        enabled = true;
        inherit (list) description;
      }) [
        {
          repo = "dns-blocklists";
          file = "pro.txt";
          description = "Multi PRO";
        }
        {
          repo = "dns-blocklists";
          file = "tif.txt";
          description = "Threat Intelligence Feeds";
        }
        {
          repo = "dns-blocklists";
          file = "dyndns.txt";
          description = "Dynamic DNS";
        }
        {
          repo = "dns-blocklists";
          file = "hoster.txt";
          description = "Badware Hoster";
        }
        {
          repo = "dns-blocklists";
          file = "spam-tlds-adblock.txt";
          description = "Most Abused TLDs";
        }
        {
          repo = "nrd";
          file = "dga30.txt";
          description = "Entropy NRDs/DGAs";
        }
      ];

    settings = {
      dns = {
        upstreams = ["127.0.0.1#5335"]; # Unbound
        interface = "eth0"; # DHCP runs here
        listeningMode = "ALL"; # also answers on wlan0, wg0, loopback

        # Local records for every host in lab.nix, expanded to <name>.home.arpa.
        hosts = lib.mapAttrsToList (name: ip: "${ip} ${name}") lab.hosts;
        domain = {
          name = "home.arpa";
          local = true;
        };
        expandHosts = true;
      };

      # Leases above .100, statics live below.
      dhcp = {
        active = true;
        start = "10.42.0.100";
        end = "10.42.0.200";
        router = lab.gateway;
        leaseTime = "24h";
        ipv6 = false;
        hosts = [
          "bc:24:11:b3:74:86,${lab.hosts.celadon},celadon,infinite"
          "bc:24:11:00:00:24,${lab.hosts.cinnabar},cinnabar,infinite"
        ];
      };
    };
  };

  # Reachable on eth0 and wg0 only (10.42.0.1/admin). On wlan0, port 80 goes to Traefik.
  # Set the password after first boot with: sudo pihole setpassword
  services.pihole-web = {
    enable = true;
    ports = [80];
  };
}
