variable "pve_api_url" {
  type        = string
  description = "The full API URL of your Proxmox node (e.g., https://192.168.5.144:8006/)"
}

variable "pve_api_user" {
  type    = string
  default = "root@pam"
}

variable "pve_api_password" {
  type      = string
  sensitive = true
}

variable "ssh_public_key" {
  type        = string
  description = "The public SSH key injected into the VMs Cloud-Init configuration"
}
