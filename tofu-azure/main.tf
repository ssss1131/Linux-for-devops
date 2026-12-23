terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "nc_ttp" {
  name     = "nc-ttp"
  location = var.location
}

resource "azurerm_network_interface" "node" {
  for_each            = var.nodes
  name                = "${each.key}-nic"
  resource_group_name = azurerm_resource_group.nc_ttp.name
  location            = azurerm_resource_group.nc_ttp.location

  ip_configuration {
    name                          = "main"
    subnet_id                     = azurerm_subnet.nc_ttp.id
    private_ip_address_allocation = "Static"
    private_ip_address            = each.value.ip
    public_ip_address_id          = each.value.public_ip ? azurerm_public_ip.node[each.key].id : null
  }
}

resource "azurerm_linux_virtual_machine" "node" {
  for_each              = var.nodes
  name                  = each.key
  resource_group_name   = azurerm_resource_group.nc_ttp.name
  location              = azurerm_resource_group.nc_ttp.location
  size                  = each.value.size
  admin_username        = "vagrant"
  network_interface_ids = [azurerm_network_interface.node[each.key].id]

  admin_ssh_key {
    username   = "vagrant"
    public_key = file("${path.module}/../keys/ansible_control.pub")
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }
}

resource "terraform_data" "ansible" {
  triggers_replace = [for vm in azurerm_linux_virtual_machine.node : vm.virtual_machine_id]

  connection {
    type        = "ssh"
    host        = azurerm_public_ip.node["nc-ttp-ops"].ip_address
    user        = "vagrant"
    private_key = file("${path.module}/../keys/ansible_control")
    timeout     = "10m"
  }

  provisioner "remote-exec" {
    inline = [
      "cloud-init status --wait || true",
      "echo 'DPkg::Lock::Timeout \"300\";' | sudo tee /etc/apt/apt.conf.d/99lock-timeout",
      "sudo mkdir -p /vagrant/keys",
      "sudo chown -R vagrant:vagrant /vagrant",
      "chmod 700 /vagrant/keys",
    ]
  }

  provisioner "file" {
    source      = "${path.module}/../keys/"
    destination = "/vagrant/keys"
  }

  provisioner "file" {
    source      = "${path.module}/../bootstrap"
    destination = "/vagrant"
  }

  provisioner "file" {
    source      = "${path.module}/../ansible"
    destination = "/vagrant"
  }

  provisioner "remote-exec" {
    inline = [
      "set -e",
      "sudo bash /vagrant/bootstrap/ops.sh",
      "cd /vagrant/ansible",
      "ansible all -m wait_for_connection",
      "ansible-playbook site.yml",
    ]
  }

  depends_on = [
    azurerm_subnet_network_security_group_association.nc_ttp,
    azurerm_subnet_nat_gateway_association.nc_ttp,
    azurerm_nat_gateway_public_ip_association.nc_ttp,
  ]
}

resource "local_file" "cloud_ip" {
  filename   = "${path.module}/../cloud_ip"
  content    = azurerm_public_ip.node["nc-ttp-ops"].ip_address
  depends_on = [terraform_data.ansible]
}
