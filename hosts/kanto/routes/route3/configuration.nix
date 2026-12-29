{...}: {
  imports = [
    # Proxmox LXC.
    ../../../common/optional/lxc.nix
    # Include services for this host.
    ../../../common/services/vaultwarden.nix
    # Include our secrets for this host.
    ./secrets
  ];

  # Don't change this ...
  system.stateVersion = "26.05";
}
