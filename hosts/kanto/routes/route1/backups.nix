{...}: {
  imports = [../../../common/optional/borgmatic.nix];

  backups = {
    repository = "gwqqfm0h";
    directories = [
      "/var/lib/opencloud"
      # Generated on first start, holds the secrets our data depends on.
      "/etc/opencloud/opencloud.yaml"
    ];
  };
}
