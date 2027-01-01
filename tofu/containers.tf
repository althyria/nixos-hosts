# Every town and route that is a container. Memory and swap are in MB, disks in GB.
locals {
  containers = {
    vermilion = { id = 101, cores = 2, memory = 2048, swap = 1024, disk = 16 }
    saffron   = { id = 102, cores = 4, memory = 2048, swap = 1024, disk = 32 }
    route1    = { id = 103, cores = 2, memory = 2048, swap = 2048, disk = 64 }
    route2    = { id = 104, cores = 4, memory = 2048, swap = 2048, disk = 64 }
    route3    = { id = 105, cores = 2, memory = 2048, swap = 512, disk = 16 }
    route4    = { id = 106, cores = 1, memory = 2048, swap = 512, disk = 16 }
    lavender  = { id = 107, cores = 1, memory = 2048, swap = 512, disk = 16 }
    route5    = { id = 108, cores = 1, memory = 2048, swap = 512, disk = 8 }
    fuchsia   = { id = 110, cores = 8, memory = 14336, swap = 512, disk = 32 }
    route6    = { id = 111, cores = 1, memory = 2048, swap = 512, disk = 8 }
    route7    = { id = 112, cores = 1, memory = 2048, swap = 512, disk = 8 }
  }
}

resource "proxmox_virtual_environment_container" "guest" {
  for_each = local.containers

  node_name    = "kanto"
  vm_id        = each.value.id
  unprivileged = true

  cpu {
    cores = each.value.cores
  }

  memory {
    dedicated = each.value.memory
    swap      = each.value.swap
  }

  disk {
    datastore_id = "local-lvm"
    size         = each.value.disk
  }

  # Proxmox's defaults, as leaving them out would remove the console.
  console {}

  # Nix needs it to build in a sandbox.
  features {
    nesting = true
  }

  initialization {
    hostname = each.key

    dns {
      domain  = "home.arpa"
      servers = [var.hosts.dns1]
    }

    ip_config {
      ipv4 {
        address = "${var.hosts[each.key]}/24"
        gateway = var.hosts.dns1
      }
    }
  }

  network_interface {
    name     = "eth0"
    firewall = true
  }

  operating_system {
    type             = "nixos"
    template_file_id = "local:vztmpl/nixos-image-lxc-proxmox-26.05pre-git-x86_64-linux.tar.xz"
  }

  lifecycle {
    # Destroying a guest takes its disks along.
    prevent_destroy = true

    ignore_changes = [
      # Only matters when we create one, and Proxmox doesn't remember it.
      operating_system[0].template_file_id,
      # route4's backup disk, which only root may attach.
      mount_point,
    ]
  }
}

import {
  for_each = var.import ? local.containers : {}
  to       = proxmox_virtual_environment_container.guest[each.key]
  id       = "kanto/${each.value.id}"
}
