terraform {
  required_providers {
    vsphere = {
      source  = "hashicorp/vsphere"
      version = ">= 2.4.0"
    }
  }
}

provider "vsphere" {
  user                 = var.vsphere_user
  password             = var.vsphere_password
  vsphere_server       = var.vsphere_server
  allow_unverified_ssl = true
}

# Para usar preenchido com arquivo terraform.tfvars
variable "vsphere_user" {
  type        = string
  description = "Usuário do vCenter (ex: administrator@vsphere.local)"
}

# Para usar preenchido com arquivo terraform.tfvars
variable "vsphere_password" {
  type        = string
  description = "Senha do vCenter"
  sensitive   = true
}

# Para usar preenchido com arquivo terraform.tfvars
variable "vsphere_server" {
  type        = string
  description = "FQDN ou IP do vCenter (ex: vcsa.lab.local)"
}

# variable "vsphere_user"     {}
# variable "vsphere_password" { sensitive = true }
# variable "vsphere_server"   {}

variable "vsphere_datacenter" { default = "VCF-Datacenter" }
variable "vsphere_datastore"  { default = "DATA-NVME-HKM5" }
variable "vsphere_host"       { default = "esx01.virtualizandoaju.com.br" }

# Portgroups
variable "net_mgmt"    { default = "DVPG_FOR_PROXMOX" }
variable "net_ceph"    { default = "DVPG_FOR_CEPH" }

# Nomes das VMs e caminhos das ISOs
variable "pve_vm_names" {
  default = ["proxmox141", "proxmox142", "proxmox143"]
}

variable "pve_iso_paths" {
  default = [
    "ISOs/proxmox-ve_9.1-1.iso-auto-proxmox141.iso",
    "ISOs/proxmox-ve_9.1-1.iso-auto-proxmox142.iso",
    "ISOs/proxmox-ve_9.1-1.iso-auto-proxmox143.iso",
  ]
}