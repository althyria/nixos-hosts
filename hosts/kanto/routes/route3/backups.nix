{...}: {
  imports = [../../../common/optional/borgmatic.nix];

  backups = {
    directories = ["/var/lib/vaultwarden"];
    # Vaultwarden can download the icons again.
    exclude = [
      "/var/lib/vaultwarden/icon_cache"
      "/var/lib/vaultwarden/tmp"
    ];
    sqliteDatabases.vaultwarden = "/var/lib/vaultwarden/db.sqlite3";
  };
}
