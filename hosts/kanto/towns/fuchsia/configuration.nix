{lib, ...}: {
  imports = [
    # Proxmox LXC
    ../../../common/optional/lxc.nix
    # Services
    ../../../common/services/factorio.nix
    ../../../common/services/minecraft.nix
    ../../../common/services/terraria.nix
    # Backups
    ./backups.nix
  ];

  # The game servers aren't free software.
  nixpkgs.config.allowUnfreePredicate = package:
    lib.elem (lib.getName package) ["factorio-headless" "forge-server" "terraria-server"];

  # The release this host was installed with, don't change it.
  system.stateVersion = "26.05";
}
