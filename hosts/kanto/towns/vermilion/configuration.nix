{...}: {
  imports = [
    # Proxmox LXC.
    ../../../common/optional/lxc.nix
    # Include services for this host.
    ../../../common/services/traefik
    ../../../common/services/crowdsec
    ../../../common/services/authelia
    # Include backups for this host.
    ./backups.nix
    # Include our secrets for this host.
    ./secrets
  ];

  # Don't change this ...
  system.stateVersion = "26.05";
}
