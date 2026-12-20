output "lxc_ctid" {
  description = "Proxmox Container ID (CTID)"
  value       = proxmox_virtual_environment_container.media_lxc.vm_id
}

output "lxc_ip" {
  description = "Static IP of the Media LXC (without CIDR)"
  value       = split("/", var.lxc_ipv4_cidr)[0]
}

output "next_step" {
  description = "Next command to configure Proxmox host passthrough + deploy Docker stack"
  value       = "Update ansible/inventory/hosts.yml with IP ${split("/", var.lxc_ipv4_cidr)[0]} and CTID ${proxmox_virtual_environment_container.media_lxc.vm_id}, then run: make deploy"
}
