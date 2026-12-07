{modulesPath, ...}: {
  imports = [
    # Global configuration.
    ../../../global/age.nix
    ../../../global/common.nix
    # Include containers for this host.
    ../../../../modules/containers/opengist
    # Include services for this host.
    ../../../../modules/services/forgejo
    # Include backups for this host.
    ./backups
    # Include our secrets for this host.
    ./secrets
    # Proxmox LXC.
    (modulesPath + "/virtualisation/proxmox-lxc.nix")
  ];

  # Configuration for Nix.
  nix.settings = {
    sandbox = false;
  };

  # Setup ProxmoxLXC.
  proxmoxLXC = {
    manageNetwork = false;
    privileged = false;
  };

  # Let Proxmox host handle fstrim
  services.fstrim.enable = false;

  # Open ports for our services.
  networking.firewall.allowedTCPPorts = [3000 9200];

  # LXC networking needs the firewall opened for sshd explicitly.
  services.openssh.openFirewall = true;

  # Cache DNS lookups to improve performance
  services.resolved.settings.Resolve = {
    Cache = "yes";
    CacheFromLocalhost = "yes";
  };

  # Don't change this ...
  system.stateVersion = "26.05";
}
