resource "vsphere_virtual_machine" "proxmox_nested" {
  count            = length(var.pve_vm_names)
  name             = var.pve_vm_names[count.index]
  resource_pool_id = data.vsphere_resource_pool.pool.id
  datastore_id     = data.vsphere_datastore.ds.id
  host_system_id   = data.vsphere_host.host.id

  num_cpus = 4
  memory   = 16384
  guest_id = "debian13_64Guest"

  # Habilitar nested virtualization
  nested_hv_enabled = true

  # Disco
  disk {
    label = "disk0"
    size  = 40 # GB
  }

  # 4 NICs
  # 1 - mgmt
  network_interface {
    network_id   = data.vsphere_network.mgmt.id
    adapter_type = "vmxnet3"
  }

  # 2 - mgmt
  network_interface {
    network_id   = data.vsphere_network.mgmt.id
    adapter_type = "vmxnet3"
  }

  # 3 - ceph
  network_interface {
    network_id   = data.vsphere_network.ceph.id
    adapter_type = "vmxnet3"
  }

  # 4 - ceph
  network_interface {
    network_id   = data.vsphere_network.ceph.id
    adapter_type = "vmxnet3"
  }

  # CD-ROM com ISO auto de cada nó
  cdrom {
    datastore_id = data.vsphere_datastore.ds.id
    path         = var.pve_iso_paths[count.index]
  }

  # Não vamos esperar IP do guest (instalação, sem OS ainda)
  wait_for_guest_net_timeout = 0
  wait_for_guest_ip_timeout  = 0
}
