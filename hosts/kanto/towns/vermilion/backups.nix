{...}: {
  imports = [../../../common/optional/borgmatic.nix];

  backups = {
    repository = "ezrdcyum";
    directories = [
      "/var/lib/traefik"
      "/var/lib/crowdsec"
      "/var/lib/authelia-main"
    ];
    sqliteDatabases = {
      authelia = "/var/lib/authelia-main/db.sqlite3";
      crowdsec = "/var/lib/crowdsec/data/crowdsec.db";
    };
  };
}
