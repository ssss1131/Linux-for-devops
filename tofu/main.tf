terraform {
  required_providers {
    vagrant = {
      source  = "bmatcuk/vagrant"
      version = "~> 4.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "~> 2.5"
    }
  }
}

resource "local_file" "nodes" {
  filename = "${path.module}/../nodes.json"
  content  = jsonencode({ box = var.box, nodes = var.nodes })
}

resource "vagrant_vm" "nc_ttp" {
  name            = "nc-ttp"
  vagrantfile_dir = "${path.module}/.."

  env = {
    NODES_HASH       = md5(local_file.nodes.content)
    VAGRANTFILE_HASH = md5(file("${path.module}/../Vagrantfile"))
  }

  depends_on = [local_file.nodes]
}
