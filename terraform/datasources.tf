data "vsphere_datacenter" "dc" {
  name = var.vsphere_datacenter
}

data "vsphere_datastore" "ds" {
  name          = var.vsphere_datastore
  datacenter_id = data.vsphere_datacenter.dc.id
}

data "vsphere_host" "host" {
  name          = var.vsphere_host
  datacenter_id = data.vsphere_datacenter.dc.id
}

# Resource pool raiz do host
data "vsphere_resource_pool" "pool" {
  name          = "Proxmox"
  datacenter_id = data.vsphere_datacenter.dc.id
}

# Redes
data "vsphere_network" "mgmt" {
  name          = var.net_mgmt
  datacenter_id = data.vsphere_datacenter.dc.id
}

data "vsphere_network" "ceph" {
  name          = var.net_ceph
  datacenter_id = data.vsphere_datacenter.dc.id
}