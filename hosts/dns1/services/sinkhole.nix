{
  lib,
  lab,
  ...
}: {
  # Pi-hole: ad blocking DNS for the lab.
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
        interface = "lab";
        listeningMode = "ALL"; # also answers on house, wg0, loopback

        # Local records for every host in lab.nix, expanded to <name>.home.arpa.
        hosts = lib.mapAttrsToList (name: ip: "${ip} ${name}") lab.hosts;
        domain = {
          name = "home.arpa";
          local = true;
        };
        expandHosts = true;
      };

      # The house shares our switch, and the Asus already hands out its addresses.
      dhcp.active = false;
    };
  };

  # Our setup loads the blocklists through this, and the firewall keeps it to dns1 itself. To look
  # at it: ssh -L 8080:localhost:80 dns1, then http://localhost:8080/admin
  services.pihole-web = {
    enable = true;
    ports = [80];
  };
}
