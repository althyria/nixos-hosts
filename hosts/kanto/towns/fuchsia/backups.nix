{...}: {
  imports = [../../../common/optional/borgmatic.nix];

  backups.directories = [
    # /var/lib/factorio only links to it, and Borg would save just the link.
    "/var/lib/private/factorio/saves"
    "/var/lib/minecraft/kanto"
    "/var/lib/terraria/worlds"
  ];
}
