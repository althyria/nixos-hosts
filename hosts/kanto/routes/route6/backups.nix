{...}: {
  imports = [../../../common/optional/borgmatic.nix];

  backups = {
    # /var/lib/mealie only links to it, and Borg would save just the link.
    directories = ["/var/lib/private/mealie"];
    sqliteDatabases.mealie = "/var/lib/private/mealie/mealie.db";
  };
}
