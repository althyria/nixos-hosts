# Creates and changes our guests on Proxmox. NixOS takes care of what runs inside them, and Ansible
# of Proxmox itself. Run it with `just tofu`, which hands it our token and addresses.
terraform {
  required_providers {
    proxmox = {
      source = "bpg/proxmox"
    }
  }

  # The state may hold secrets, and stays on this machine. If it's lost, `-var import=true` makes a
  # new one from what's on Proxmox.
  encryption {
    key_provider "pbkdf2" "passphrase" {
      passphrase = var.state_passphrase
    }

    method "aes_gcm" "default" {
      keys = key_provider.pbkdf2.passphrase
    }

    state {
      method   = method.aes_gcm.default
      enforced = true
    }

    # A saved plan holds the same secrets.
    plan {
      method   = method.aes_gcm.default
      enforced = true
    }
  }
}

# Its token comes from PROXMOX_VE_API_TOKEN.
provider "proxmox" {
  endpoint = var.endpoint
}

variable "endpoint" {
  type    = string
  default = "https://kanto.home.arpa:8006/"
}

variable "state_passphrase" {
  type      = string
  sensitive = true
}

variable "hosts" {
  description = "Every address in lab.nix, by name."
  type        = map(string)
}

variable "import" {
  description = "Take over guests that exist, but aren't in our state yet."
  type        = bool
  default     = false
}
