{lib, ...}: let
  # Every key in keys/borg gets its own repository, named after the host.
  keyDir = ../../../keys/borg;
  hosts = map (lib.removeSuffix ".pub") (lib.attrNames (builtins.readDir keyDir));
in {
  # Onsite copy of every host's backups. A key only opens the repository of its own host.
  services.borgbackup.repos = lib.genAttrs hosts (host: {
    path = "/srv/backups/${host}";
    authorizedKeys = [(lib.fileContents (keyDir + "/${host}.pub"))];
  });
}
