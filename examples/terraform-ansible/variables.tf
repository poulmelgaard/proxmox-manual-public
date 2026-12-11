variable "proxmox_endpoint" {
  type        = string
  description = "HTTPS URL for the VE node, without /api2/json."
}

variable "node_name" {
  type        = string
  description = "Node that hosts the template and the pilot VM."
}

variable "template_id" {
  type        = number
  description = "VM ID of the Debian Cloud-Init template."
}

variable "vm_id" {
  type        = number
  description = "Unused VM ID in the cluster."
}

variable "vm_name" {
  type    = string
  default = "debian-pilot"
}

variable "datastore_id" {
  type        = string
  description = "Target datastore for the cloned disks and Cloud-Init drive."
}

variable "bridge" {
  type    = string
  default = "vmbr1"
}

variable "vlan_id" {
  type    = number
  default = 110
}

variable "ipv4_cidr" {
  type        = string
  description = "Unused static IPv4 address with prefix, for example 10.10.110.120/24."

  validation {
    condition     = can(cidrnetmask(var.ipv4_cidr))
    error_message = "Specify an IPv4 address with a CIDR prefix."
  }
}

variable "ipv4_gateway" {
  type        = string
  description = "Gateway on the VM VLAN."
}

variable "dns_servers" {
  type        = list(string)
  description = "DNS resolver addresses reachable from the VM."
}

variable "ssh_public_key_path" {
  type        = string
  description = "Path to an existing OpenSSH public key (.pub)."
}
