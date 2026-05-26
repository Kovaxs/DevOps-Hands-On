terraform {
  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "0.71.0" # Keeps your provider version locked and stable
    }
  }
}

provider "proxmox" {
  endpoint = var.pve_api_url
  username = var.pve_api_user
  password = var.pve_api_password
  insecure = true

  ssh {
    agent       = true # Disables the local Mac ssh-agent requirement
    username    = "root"
    private_key = file("/Users/kovaxs/.ssh/id_ed25519") # Forcefully injects your private key directly
  }
}
