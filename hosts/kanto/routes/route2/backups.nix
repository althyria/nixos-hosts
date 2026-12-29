{...}: {
  imports = [../../../common/optional/borgmatic.nix];

  backups = {
    repository = "qgzch88i";
    directories = ["/var/lib/immich"];
    # Immich can generate these again.
    exclude = [
      "/var/lib/immich/thumbs/*"
      "/var/lib/immich/encoded-video/*"
    ];
  };

  services.borgmatic.settings.postgresql_databases = [
    {
      name = "immich";
      format = "custom";
      username = "postgres";
    }
  ];
}
