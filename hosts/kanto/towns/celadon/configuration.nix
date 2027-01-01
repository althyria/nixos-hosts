{inputs, ...}: {
  imports = [
    # Containers
    ../../../common/containers/media-stack
    # Services
    ../../../common/services/mpd.nix
    # Shared options
    ../../../common/optional/static-address.nix
    ../../../common/optional/pull-deploy.nix
    # Backups
    ./backups.nix
    # Hardware scan
    ./hardware-configuration.nix
    # Disk layout
    inputs.disko.nixosModules.disko
    ./disko.nix
  ];

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  networking.hostName = "celadon";

  # Lets us use docker without sudo.
  users.users.serenity.extraGroups = ["docker"];

  virtualisation = {
    docker = {
      enable = true;
      liveRestore = false;
    };
    oci-containers.backend = "docker";
  };

  # The release this host was installed with, don't change it.
  system.stateVersion = "25.11";
}
