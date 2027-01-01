{...}: {
  imports = [
    # Proxmox LXC
    ../../../common/optional/lxc.nix
    # Services
    ../../../common/services/traefik
    ../../../common/services/crowdsec
    ../../../common/services/authelia
    ../../../common/services/homepage.nix
    # Backups
    ./backups.nix
    # Secrets
    ./secrets
  ];

  # The release this host was installed with, don't change it.
  system.stateVersion = "26.05";
}
