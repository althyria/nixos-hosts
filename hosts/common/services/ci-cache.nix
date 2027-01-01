{
  lab,
  pkgs,
  ...
}: let
  port = 8060;
  runs = "/actions/workflows/ci.yml/runs";
in {
  # GitHub answers 60 questions an hour for our whole network. Every host that deploys itself asks
  # whether a commit passed CI, so we ask once and remember the answer for all of them.
  services.nginx = {
    enable = true;
    resolver = {
      addresses = [lab.gateway];
      ipv6 = false;
    };

    proxyCachePath.ci = {
      enable = true;
      keysZoneName = "ci";
      keysZoneSize = "1m";
      maxSize = "10m";
    };

    virtualHosts.ci-cache = {
      listen = [
        {
          addr = "0.0.0.0";
          inherit port;
        }
      ];

      locations = {
        "/".return = "404";
        # A variable in the address makes nginx look it up again when it changes.
        "= ${runs}".extraConfig = ''
          limit_except GET { deny all; }
          proxy_pass https://api.github.com/repos/althyria/nixos-hosts${runs}$is_args$args;
          proxy_ssl_server_name on;
          proxy_ssl_verify on;
          proxy_ssl_verify_depth 3; # GitHub's chain is longer than the default of 1
          proxy_ssl_trusted_certificate ${pkgs.cacert}/etc/ssl/certs/ca-bundle.crt;

          # Only real answers, and short enough to hear soon that CI is done.
          proxy_cache ci;
          proxy_cache_valid 200 2m;
          proxy_ignore_headers Cache-Control Expires Set-Cookie Vary;
          # When several ask at once, only the first one goes to GitHub.
          proxy_cache_lock on;
        '';
      };
    };
  };

  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s ${lab.subnets.lab} --dport ${toString port} -j nixos-fw-accept
  '';
}
