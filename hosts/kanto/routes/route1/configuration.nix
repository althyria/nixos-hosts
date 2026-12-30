{...}: {
  imports = [
    # Proxmox LXC
    ../../../common/optional/lxc.nix
    # Deploys itself
    ../../../common/optional/pull-deploy.nix
    # Services
    ../../../common/services/opencloud.nix
    # Backups
    ./backups.nix
  ];

  # The release this host was installed with, don't change it.
  system.stateVersion = "26.05";
}
