{...}: {
  imports = [
    # Proxmox LXC.
    ../../../common/optional/lxc.nix
    # Include services for this host.
    ../../../common/services/opencloud.nix
    # Include backups for this host.
    ./backups.nix
  ];

  # Don't change this ...
  system.stateVersion = "26.05";
}
