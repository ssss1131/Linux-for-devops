variable "box" {
  description = "Vagrant box (OS image) for all VMs"
  type        = string
  default     = "bento/ubuntu-24.04"
}

variable "nodes" {
  description = "All NC-TTP virtual machines"
  type = list(object({
    name      = string
    ip        = string
    cpus      = number
    memory    = number
    ports     = list(object({ guest = number, host = number }))
    bootstrap = string
  }))

  default = [
    {
      name      = "nc-ttp-ops"
      ip        = "192.168.56.13"
      cpus      = 1
      memory    = 1536
      ports     = [{ guest = 3000, host = 3000 }]
      bootstrap = "bootstrap/ops.sh"
    },
    {
      name      = "nc-ttp-web"
      ip        = "192.168.56.10"
      cpus      = 1
      memory    = 1024
      ports     = [{ guest = 80, host = 8080 }]
      bootstrap = "bootstrap/node.sh"
    },
    {
      name      = "nc-ttp-app"
      ip        = "192.168.56.11"
      cpus      = 4
      memory    = 4096
      ports     = []
      bootstrap = "bootstrap/node.sh"
    },
    {
      name      = "nc-ttp-db"
      ip        = "192.168.56.12"
      cpus      = 1
      memory    = 2048
      ports     = []
      bootstrap = "bootstrap/node.sh"
    },
  ]
}
