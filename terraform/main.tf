# 1. Upload the configuration file directly to your Proxmox storage snippets directory
resource "proxmox_virtual_environment_file" "cloud_config" {
  content_type = "snippets"
  datastore_id = "local"
  node_name    = "prox"

  source_raw {
    # We replaced the data block with the native templatefile() function
    data = templatefile("${path.module}/user_data.yml", {
      ssh_public_key = var.ssh_public_key
    })
    file_name = "k3s_cloud_init.yml"
  }
}

# 2. Provision your 3 Kubernetes companion VMs
resource "proxmox_virtual_environment_vm" "k3s_nodes" {
  count       = 3
  name        = "ubuntu-node-${count.index + 1}"
  description = "Managed by Terraform - Kubernetes Cluster Node"
  tags        = ["kubernetes", "ubuntu"]

  node_name = "prox"
  vm_id     = 805 + count.index

  clone {
    vm_id = 9005
  }

  cpu {
    cores = 2
    type  = "host"
  }

  memory {
    dedicated = 8192
  }

  network_device {
    bridge = "vmbr0"
  }

  initialization {
    interface = "ide0"

    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }

    # 2. We inject the file into both slots to guarantee Ubuntu reads it on boot
    user_data_file_id   = proxmox_virtual_environment_file.cloud_config.id
    vendor_data_file_id = proxmox_virtual_environment_file.cloud_config.id
  }
}
