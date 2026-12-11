locals {
  guest_user = "automation"
  guest_ip   = split("/", var.ipv4_cidr)[0]
}

resource "proxmox_virtual_environment_vm" "pilot" {
  name      = var.vm_name
  node_name = var.node_name
  vm_id     = var.vm_id
  started   = true

  clone {
    vm_id        = var.template_id
    full         = true
    datastore_id = var.datastore_id
  }

  cpu {
    cores = 2
  }

  memory {
    dedicated = 2048
  }

  agent {
    enabled = true
  }

  network_device {
    bridge  = var.bridge
    model   = "virtio"
    vlan_id = var.vlan_id
  }

  initialization {
    datastore_id = var.datastore_id

    dns {
      servers = var.dns_servers
    }

    ip_config {
      ipv4 {
        address = var.ipv4_cidr
        gateway = var.ipv4_gateway
      }
    }

    user_account {
      username = local.guest_user
      keys     = [trimspace(file(pathexpand(var.ssh_public_key_path)))]
    }
  }
}
