# VPC and the Private Network shared by Kapsule and PostgreSQL
# (docs/scaleway.md §4.1). The data services get no public endpoint.

terraform {
  required_providers {
    scaleway = { source = "scaleway/scaleway" }
  }
}

variable "name" {
  type = string
}

variable "cidr" {
  description = "IPv4 subnet of the Private Network."
  type        = string
}

resource "scaleway_vpc" "this" {
  name = var.name
}

resource "scaleway_vpc_private_network" "this" {
  name   = var.name
  vpc_id = scaleway_vpc.this.id
  ipv4_subnet {
    subnet = var.cidr
  }
}

output "private_network_id" {
  value = scaleway_vpc_private_network.this.id
}

output "cidr" {
  value = var.cidr
}
