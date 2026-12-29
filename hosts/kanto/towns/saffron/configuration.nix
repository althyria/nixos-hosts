{...}: {
  imports = [
    # Proxmox LXC
    ../../../common/optional/lxc.nix
    # Containers
    ../../../common/containers/opengist
    # Services
    ../../../common/services/forgejo.nix
    # Backups
    ./backups.nix
    # Secrets
    ./secrets
  ];

  # The release this host was installed with, don't change it.
  system.stateVersion = "26.05";
}
