{...}: {
  imports = [
    # Proxmox LXC
    ../../../common/optional/lxc.nix
    # Deploys itself
    ../../../common/optional/pull-deploy.nix
    # Services
    ../../../common/services/forgejo.nix
    ../../../common/services/opengist
    # Backups
    ./backups.nix
    # Secrets
    ./secrets
  ];

  # The release this host was installed with, don't change it.
  system.stateVersion = "26.05";
}
