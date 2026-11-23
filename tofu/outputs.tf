output "machine_names" {
  value = vagrant_vm.nc_ttp.machine_names
}

output "ips" {
  value = { for node in var.nodes : node.name => node.ip }
}
