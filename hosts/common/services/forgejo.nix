{config, ...}: {
  services.forgejo = {
    enable = true;
    stateDir = "/var/lib/forgejo";

    database = {
      host = "127.0.0.1";
      name = "forgejo";
      path = "/var/lib/forgejo/data/forgejo.db";
      type = "sqlite3";
      user = "forgejo";
      passwordFile = config.age.secrets.forgejo-dbpassword.path;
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
      log.LEVEL = "Info";
    };
  };

  # Traefik reaches us over the LAN.
  networking.firewall.allowedTCPPorts = [3000];
}
