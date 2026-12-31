# Our virtual machines. NixOS sets their address itself.
locals {
  vms = {
    celadon  = { id = 100, cores = 4, memory = 8192, disk = 64 }
    cinnabar = { id = 109, cores = 4, memory = 8192, disk = 80 }
  }
}

resource "proxmox_virtual_environment_vm" "guest" {
  for_each = local.vms

  node_name     = "kanto"
  vm_id         = each.value.id
  name          = each.key
  bios          = "ovmf"
  scsi_hardware = "virtio-scsi-single"

  # Restarting takes its services down, so we choose when.
  reboot_after_update = false

  cpu {
    cores = each.value.cores
    type  = "host"
  }

  memory {
    dedicated = each.value.memory
  }

  efi_disk {
    datastore_id = "local-lvm"
    type         = "4m"
  }

  disk {
    interface    = "scsi0"
    datastore_id = "local-lvm"
    size         = each.value.disk
    discard      = "on"
    iothread     = true
  }

  network_device {
    bridge   = "vmbr0"
    firewall = true
  }

  operating_system {
    type = "l26"
  }

  lifecycle {
    # Destroying a guest takes its disks along.
    prevent_destroy = true

    ignore_changes = [
      # celadon's media disk and graphics card, which only root may attach.
      disk,
      hostpci,
      # What we installed them from.
      cdrom,
      boot_order,
    ]
  }
}

import {
  for_each = var.import ? local.vms : {}
  to       = proxmox_virtual_environment_vm.guest[each.key]
  id       = "kanto/${each.value.id}"
}
