variable "proxmox_endpoint" {
  description = "Proxmox API URL (e.g. https://192.168.1.10:8006/)"
  type        = string
}

variable "proxmox_api_token" {
  description = "Proxmox API token in format user@realm!tokenid=secret"
  type        = string
  sensitive   = true
}

variable "proxmox_insecure" {
  description = "Skip TLS certificate verification for self-signed Proxmox certs"
  type        = bool
  default     = true
}

variable "proxmox_node" {
  description = "Exact Proxmox node hostname (check `hostname` on your Proxmox host)"
  type        = string
  default     = "pve"
}

variable "lxc_vm_id" {
  description = "Container ID (CTID) for the Media LXC"
  type        = number
  default     = 200
}

variable "lxc_hostname" {
  description = "Hostname for the Media LXC"
  type        = string
  default     = "lazyarr"
}

variable "lxc_cores" {
  description = "CPU cores cap allocated to the Media LXC"
  type        = number
  default     = 2
}

variable "lxc_memory_mb" {
  description = "RAM cap (MB) allocated to the Media LXC"
  type        = number
  default     = 4096
}

variable "lxc_swap_mb" {
  description = "Swap (MB) allocated to the Media LXC"
  type        = number
  default     = 2048
}

variable "lxc_disk_datastore" {
  description = "Proxmox storage pool for LXC rootfs (local SSD recommended for SQLite DBs)"
  type        = string
  default     = "local-lvm"
}

variable "lxc_disk_size_gb" {
  description = "Root disk size (GB, thin-provisioned) for OS, Docker images, and app configs"
  type        = number
  default     = 20
}

variable "lxc_template_file_id" {
  description = "Existing LXC template in Proxmox (check with `pveam list local`)"
  type        = string
}

variable "lxc_bridge" {
  description = "Proxmox network bridge"
  type        = string
  default     = "vmbr0"
}

variable "lxc_ipv4_cidr" {
  description = "Static IPv4 address with CIDR (e.g. 192.168.1.50/24)"
  type        = string
}

variable "lxc_gateway" {
  description = "IPv4 gateway (your Ubiquiti router IP, e.g. 192.168.1.1)"
  type        = string
}

variable "lxc_dns_servers" {
  description = "DNS servers for the LXC"
  type        = list(string)
  default     = ["192.168.1.1", "1.1.1.1"]
}

variable "lxc_ssh_public_key" {
  description = "SSH public key installed into root@<lxc> for Ansible access"
  type        = string
}
