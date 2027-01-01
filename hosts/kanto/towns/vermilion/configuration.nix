{...}: {
  imports = [
    # Proxmox LXC
    ../../../common/optional/lxc.nix
    # Deploys itself
    ../../../common/optional/pull-deploy.nix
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

  # A deploy that breaks our sites or the login is rolled back.
  services.pull-deploy.healthUrls = [
    "https://home.althyria.dev" # Traefik
    "http://127.0.0.1:9091/api/health" # Authelia
  ];

  # The release this host was installed with, don't change it.
  system.stateVersion = "26.05";
}
