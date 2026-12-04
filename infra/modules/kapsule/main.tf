# Kapsule with one node pool per zone on one Private Network
# (docs/scaleway.md §4.2).

terraform {
  required_providers {
    scaleway = { source = "scaleway/scaleway" }
  }
}

variable "name" {
  type = string
}

variable "kubernetes_version" {
  type = string
}

variable "control_plane_type" {
  description = "kapsule (mutualized, free) or kapsule-dedicated-4/8/16."
  type        = string
}

variable "private_network_id" {
  type = string
}

variable "zones" {
  type = list(string)
}

variable "node_type" {
  description = "File Storage needs a qualified type (POP2, BASIC3-X, STANDARD2-A, STANDARD3-X)."
  type        = string
}

variable "node_type_overrides" {
  description = "Node type per zone where node_type is not offered (zone => type)."
  type        = map(string)
  default     = {}
}

variable "pool_min_size" {
  type = number
}

variable "pool_max_size" {
  type = number
}

variable "root_volume_size_in_gb" {
  type    = number
  default = 20
}

resource "scaleway_k8s_cluster" "this" {
  name                        = var.name
  version                     = var.kubernetes_version
  type                        = var.control_plane_type
  cni                         = "cilium"
  private_network_id          = var.private_network_id
  delete_additional_resources = false
  # Enables the preinstalled File Storage CSI driver (StorageClass
  # sfs-standard, ReadWriteMany).
  tags = ["scw-filestorage-csi"]

  auto_upgrade {
    enable                        = true
    maintenance_window_day        = "tuesday"
    maintenance_window_start_hour = 3
  }

  autoscaler_config {
    balance_similar_node_groups = true
  }
}

resource "scaleway_k8s_pool" "zone" {
  for_each               = toset(var.zones)
  cluster_id             = scaleway_k8s_cluster.this.id
  name                   = "pool-${each.key}"
  zone                   = each.key
  node_type              = lookup(var.node_type_overrides, each.key, var.node_type)
  size                   = var.pool_min_size
  min_size               = var.pool_min_size
  max_size               = var.pool_max_size
  autoscaling            = true
  autohealing            = true
  root_volume_size_in_gb = var.root_volume_size_in_gb
  wait_for_pool_ready    = true
  # Native labels: node pool tags stop setting labels on 2027-02-28.
  labels = { "potj/zone" = each.key }

  lifecycle {
    # The autoscaler changes the size.
    ignore_changes = [size]
  }
}

output "cluster_id" {
  value = scaleway_k8s_cluster.this.id
}

output "kubeconfig" {
  sensitive = true
  value = {
    host                   = scaleway_k8s_cluster.this.kubeconfig[0].host
    token                  = scaleway_k8s_cluster.this.kubeconfig[0].token
    cluster_ca_certificate = scaleway_k8s_cluster.this.kubeconfig[0].cluster_ca_certificate
  }
}

output "kubeconfig_file" {
  sensitive = true
  value     = scaleway_k8s_cluster.this.kubeconfig[0].config_file
}
