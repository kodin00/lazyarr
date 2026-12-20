# Provisions the base unprivileged Debian 13 (Trixie) LXC for the LazyArr media stack.
# Host-level NFS mount, mp0 bind-mount, Intel iGPU (dev0), and /dev/net/tun (dev1)
# are applied right after by Ansible (ansible/playbooks/01-proxmox-host.yml) so
# Terraform does NOT require root@pam credentials.

resource "proxmox_virtual_environment_container" "media_lxc" {
  description   = "Managed by Terraform — LazyArr Docker Media Stack"
  node_name     = var.proxmox_node
  vm_id         = var.lxc_vm_id
  unprivileged  = true
  start_on_boot = true
  started       = true

  features {
    nesting = true
  }

  cpu {
    cores = var.lxc_cores
  }

  memory {
    dedicated = var.lxc_memory_mb
    swap      = var.lxc_swap_mb
  }

  disk {
    datastore_id = var.lxc_disk_datastore
    size         = var.lxc_disk_size_gb
  }

  operating_system {
    template_file_id = var.lxc_template_file_id
    type             = "debian"
  }

  network_interface {
    name   = "eth0"
    bridge = var.lxc_bridge
  }

  initialization {
    hostname = var.lxc_hostname

    dns {
      servers = var.lxc_dns_servers
    }

    ip_config {
      ipv4 {
        address = var.lxc_ipv4_cidr
        gateway = var.lxc_gateway
      }
    }

    user_account {
      keys = [trimspace(var.lxc_ssh_public_key)]
    }
  }

  # Ansible manages mp0/dev0/dev1/keyctl directly on /etc/pve/lxc/<CTID>.conf
  lifecycle {
    ignore_changes = [
      mount_point,
      device_passthrough,
      features,
    ]
  }
}
