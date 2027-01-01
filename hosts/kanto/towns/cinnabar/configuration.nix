{inputs, ...}: {
  imports = [
    # Services
    ../../../common/services/forgejo-runner.nix
    ../../../common/services/harmonia.nix
    # Shared options
    ../../../common/optional/static-address.nix
    # Hardware
    ./hardware-configuration.nix
    # Disk layout
    inputs.disko.nixosModules.disko
    ./disko.nix
    # Secrets
    ./secrets
  ];

  boot.loader = {
    systemd-boot.enable = true;
    efi.canTouchEfiVariables = true;
  };

  networking.hostName = "cinnabar";

  # The release this host was installed with, don't change it.
  system.stateVersion = "26.05";
}
