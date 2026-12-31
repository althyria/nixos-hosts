{...}: {
  services.forgejo = {
    enable = true;
    stateDir = "/var/lib/forgejo";

    database = {
      path = "/var/lib/forgejo/data/forgejo.db";
      type = "sqlite3";
    };

    settings = {
      server = {
        DOMAIN = "git.0x3b.sh";
        ROOT_URL = "https://git.0x3b.sh";

        # git.0x3b.sh leads to Traefik, so SSH clone addresses name saffron itself.
        SSH_DOMAIN = "saffron.home.arpa";
        HTTP_ADDR = "0.0.0.0";
        HTTP_PORT = 3000;
      };
      service = {
        DISABLE_REGISTRATION = true;
        ENABLE_INTERNAL_SIGNIN = false;
        ALLOW_ONLY_EXTERNAL_REGISTRATION = true;
        ENABLE_BASIC_AUTHENTICATION = false;
      };
      mailer = {
        ENABLED = true;
        PROTOCOL = "smtp";
        SMTP_ADDR = "route7.home.arpa";
        SMTP_PORT = 25;
        FROM = "Forgejo <admin@althyria.dev>";
      };
      log.LEVEL = "Info";
    };
  };

  # A deploy that breaks Forgejo is rolled back.
  services.pull-deploy.healthUrls = ["http://127.0.0.1:3000/api/healthz"];

  # Traefik reaches us over the LAN.
  networking.firewall.allowedTCPPorts = [3000];
}
