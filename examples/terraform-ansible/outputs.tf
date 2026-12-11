output "vm_id" {
  value = proxmox_virtual_environment_vm.pilot.vm_id
}

output "ansible_inventory" {
  value = templatefile("${path.module}/ansible/inventory.yml.tftpl", {
    guest_ip   = local.guest_ip
    guest_user = local.guest_user
  })
}
