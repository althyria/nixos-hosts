{...}: {
  imports = [
    # Proxmox LXC.
    ../../../common/optional/lxc.nix
    # Include services for this host.
    ../../../common/services/opencloud.nix
    # Include backups for this host.
    ./backups.nix
    # Include secrets for this host.
    ./secrets
  ];

  # Open ports for our services.
  networking.firewall.allowedTCPPorts = [9200];

  # Don't change this ...
  system.stateVersion = "26.05";
}
