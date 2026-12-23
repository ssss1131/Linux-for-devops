output "site" {
  value = "http://${azurerm_public_ip.node["nc-ttp-web"].ip_address}"
}

output "ops_ip" {
  value = azurerm_public_ip.node["nc-ttp-ops"].ip_address
}
