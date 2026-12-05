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

    dump = {
      enable = true;
      file = "forgejo-dump";
      age = "4w";
      interval = "01:00";
      type = "tar.gz";
      backupDir = "/var/lib/forgejo/dump";
    };

    settings = {
      server = {
        DOMAIN = "git.0x3b.sh";
        ROOT_URL = "https://git.0x3b.sh";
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
}
