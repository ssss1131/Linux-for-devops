resource "azurerm_virtual_network" "nc_ttp" {
  name                = "nc-ttp-network"
  resource_group_name = azurerm_resource_group.nc_ttp.name
  location            = azurerm_resource_group.nc_ttp.location
  address_space       = ["192.168.56.0/24"]
}

resource "azurerm_subnet" "nc_ttp" {
  name                 = "nc-ttp-subnet"
  resource_group_name  = azurerm_resource_group.nc_ttp.name
  virtual_network_name = azurerm_virtual_network.nc_ttp.name
  address_prefixes     = ["192.168.56.0/24"]
}

resource "azurerm_network_security_group" "nc_ttp" {
  name                = "nc-ttp-rules"
  resource_group_name = azurerm_resource_group.nc_ttp.name
  location            = azurerm_resource_group.nc_ttp.location

  security_rule {
    name                       = "ssh-to-ops"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "Internet"
    source_port_range          = "*"
    destination_address_prefix = var.nodes["nc-ttp-ops"].ip
    destination_port_range     = "22"
  }

  security_rule {
    name                       = "http-to-web"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_address_prefix      = "Internet"
    source_port_range          = "*"
    destination_address_prefix = var.nodes["nc-ttp-web"].ip
    destination_port_range     = "80"
  }
}

resource "azurerm_subnet_network_security_group_association" "nc_ttp" {
  subnet_id                 = azurerm_subnet.nc_ttp.id
  network_security_group_id = azurerm_network_security_group.nc_ttp.id
}

resource "azurerm_public_ip" "node" {
  for_each            = { for name, node in var.nodes : name => node if node.public_ip }
  name                = "${each.key}-ip"
  resource_group_name = azurerm_resource_group.nc_ttp.name
  location            = azurerm_resource_group.nc_ttp.location
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_public_ip" "nat" {
  name                = "nc-ttp-nat-ip"
  resource_group_name = azurerm_resource_group.nc_ttp.name
  location            = azurerm_resource_group.nc_ttp.location
  allocation_method   = "Static"
  sku                 = "Standard"
}

resource "azurerm_nat_gateway" "nc_ttp" {
  name                = "nc-ttp-nat"
  resource_group_name = azurerm_resource_group.nc_ttp.name
  location            = azurerm_resource_group.nc_ttp.location
  sku_name            = "Standard"
}

resource "azurerm_nat_gateway_public_ip_association" "nc_ttp" {
  nat_gateway_id       = azurerm_nat_gateway.nc_ttp.id
  public_ip_address_id = azurerm_public_ip.nat.id
}

resource "azurerm_subnet_nat_gateway_association" "nc_ttp" {
  subnet_id      = azurerm_subnet.nc_ttp.id
  nat_gateway_id = azurerm_nat_gateway.nc_ttp.id
}
