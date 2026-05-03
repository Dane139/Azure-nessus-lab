variable "resource_group_name" {
  type        = string
  description = "Name of the resource group"
}

variable "location" {
  type        = string
  description = "Azure region"
}

variable "my_ip_address" {
  type        = string
  description = "Your home public IP address for firewall rules"
}

variable "vm_size" {
  type        = string
  description = "Size of the VM"
  default     = "Standard_B2s"
}

variable "admin_username" {
  type        = string
  description = "Admin username for the VM"
}

variable "ssh_public_key_path" {
  type        = string
  description = "Path to your SSH public key"
}
