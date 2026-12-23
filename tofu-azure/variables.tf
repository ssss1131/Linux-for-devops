variable "location" {
  description = "Azure region"
  type        = string
  default     = "denmarkeast"
}

variable "nodes" {
  description = "All NC-TTP servers in Azure"
  type = map(object({
    ip        = string
    size      = string
    public_ip = bool
  }))

  default = {
    nc-ttp-ops = { ip = "192.168.56.13", size = "Standard_B1s", public_ip = true }
    nc-ttp-web = { ip = "192.168.56.10", size = "Standard_B1s", public_ip = true }
    nc-ttp-app = { ip = "192.168.56.11", size = "Standard_B1ms", public_ip = false }
    nc-ttp-db  = { ip = "192.168.56.12", size = "Standard_B1s", public_ip = false }
  }
}
