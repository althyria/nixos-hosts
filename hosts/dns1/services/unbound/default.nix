{...}: {
  # Recursive resolver behind Pi-hole, so we never depend on an upstream DNS provider.
  services.unbound = {
    enable = true;
    resolveLocalQueries = false; # Pi-hole owns port 53 and /etc/resolv.conf
    settings.server = {
      # Only Pi-hole talks to us, on loopback.
      interface = ["127.0.0.1"];
      port = 5335;
      access-control = ["127.0.0.0/8 allow"];
      do-ip6 = false;

      # Hardening.
      hide-identity = true;
      hide-version = true;
      harden-glue = true;
      harden-dnssec-stripped = true;

      # Avoid fragmentation (DNS Flag Day 2020) and keep popular records warm.
      edns-buffer-size = 1232;
      prefetch = true;

      # Rebind protection, minus your own domains whose public records
      # point at private lab addresses
      private-address = [
        "10.0.0.0/8"
        "172.16.0.0/12"
        "192.168.0.0/16"
        "169.254.0.0/16"
        "fd00::/8"
        "fe80::/10"
      ];
      private-domain = ["0x3b.sh" "althyria.dev"];
    };
  };
}
