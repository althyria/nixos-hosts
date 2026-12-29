{...}: {
  imports = [
    # Proxmox LXC.
    ../../../common/optional/lxc.nix
    # Include containers for this host.
    ../../../common/containers/opengist
    # Include services for this host.
    ../../../common/services/forgejo.nix
    # Include backups for this host.
    ./backups.nix
    # Include our secrets for this host.
    ./secrets
  ];

  # Don't change this ...
  system.stateVersion = "26.05";
}
