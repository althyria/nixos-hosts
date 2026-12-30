{modulesPath, ...}: {
  # A Proxmox VM, with its disk on VirtIO SCSI.
  imports = [
    (modulesPath + "/profiles/qemu-guest.nix")
  ];

  boot.initrd.availableKernelModules = ["virtio_pci" "virtio_scsi" "sd_mod" "sr_mod"];
}
