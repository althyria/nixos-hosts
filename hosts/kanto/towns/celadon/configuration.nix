{inputs, ...}: {
  imports = [
    # Include containers for this host.
    ../../../common/containers/media-stack
    # Include services for this host.
    ../../../common/services/mpd.nix
    # Include backups for this host.
    ./backups.nix
    # Include our secrets for this host.
    ./secrets
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    # Include the disk layout, partitioned by disko.
    inputs.disko.nixosModules.disko
    ./disko.nix
  ];

  # Use the systemd-boot EFI boot loader.
  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  # Configure our networking.
  networking = {
    hostName = "celadon";
    useDHCP = true;
  };

  # Add this host's docker group to the user account.
  users.users.serenity.extraGroups = ["docker"];

  # Manage linux containers
  virtualisation = {
    docker = {
      enable = true;
      liveRestore = false;
    };
    # Implementation to use for containers
    oci-containers.backend = "docker";
  };

  # Don't change this ...
  system.stateVersion = "25.11";
}
