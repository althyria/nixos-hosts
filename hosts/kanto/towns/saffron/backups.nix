{...}: {
  imports = [../../../common/optional/borgmatic.nix];

  backups = {
    repository = "eg54vvru";
    directories = [
      "/var/lib/opengist"
      "/var/lib/forgejo"
    ];
    sqliteDatabases = {
      forgejo = "/var/lib/forgejo/data/forgejo.db";
      opengist = "/var/lib/opengist/opengist.db";
    };
  };
}
