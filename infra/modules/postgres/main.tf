# Managed PostgreSQL (docs/scaleway.md §5): one instance with the databases
# potj and keycloak, the four roles, optionally HA and a read replica for
# MCP. Grants beyond CONNECT are the chart's db-init Job's business.

terraform {
  required_providers {
    scaleway = { source = "scaleway/scaleway" }
    random   = { source = "hashicorp/random" }
  }
}

variable "name" {
  type = string
}

variable "node_type" {
  type = string
}

variable "ha" {
  type = bool
}

variable "read_replica" {
  type = bool
}

variable "volume_size_in_gb" {
  type = number
}

variable "private_network_id" {
  type = string
}

variable "backup_retention_days" {
  type    = number
  default = 14
}

locals {
  # role => database it owns or uses, and its Scaleway permission there.
  # potj_app/potj_mcp: readwrite/readonly give CONNECT; the real table
  # rights come from db-init (default privileges). Scaleway reports them as
  # "custom" later, hence ignore_changes below.
  users = {
    potj_admin = { database = "potj", permission = "all" }
    potj_app   = { database = "potj", permission = "readwrite" }
    potj_mcp   = { database = "potj", permission = "readonly" }
    keycloak   = { database = "keycloak", permission = "all" }
  }
}

# Scaleway requires at least one digit, upper case, lower case and special
# character, for the instance and for users. The special characters are
# URL-safe: passwords go into DSNs (gomcp) unescaped.
resource "random_password" "instance_admin" {
  length           = 32
  min_upper        = 2
  min_lower        = 2
  min_numeric      = 2
  min_special      = 2
  override_special = "-_."
}

resource "scaleway_rdb_instance" "this" {
  name                      = var.name
  engine                    = "PostgreSQL-17"
  node_type                 = var.node_type
  is_ha_cluster             = var.ha
  volume_type               = "sbs_5k"
  volume_size_in_gb         = var.volume_size_in_gb
  encryption_at_rest        = true
  disable_backup            = false
  backup_schedule_frequency = 24
  backup_schedule_retention = var.backup_retention_days
  # Instance-level admin (Scaleway's "rdb" role); used only for one-off
  # maintenance, never by the application.
  user_name = "instance_admin"
  password  = random_password.instance_admin.result

  # Private Network only: no load_balancer block, so no public endpoint.
  private_network {
    pn_id       = var.private_network_id
    enable_ipam = true
  }
}

resource "scaleway_rdb_read_replica" "mcp" {
  count       = var.read_replica ? 1 : 0
  instance_id = scaleway_rdb_instance.this.id
  same_zone   = false
  private_network {
    private_network_id = var.private_network_id
    enable_ipam        = true
  }
}

resource "scaleway_rdb_database" "db" {
  for_each    = toset(["potj", "keycloak"])
  instance_id = scaleway_rdb_instance.this.id
  name        = each.key
}

resource "random_password" "user" {
  for_each = local.users
  length   = 32
  # Same rules as instance_admin; URL-safe for gomcp's DSN.
  min_upper        = 2
  min_lower        = 2
  min_numeric      = 2
  min_special      = 2
  override_special = "-_."
}

resource "scaleway_rdb_user" "user" {
  for_each    = local.users
  instance_id = scaleway_rdb_instance.this.id
  name        = each.key
  password    = random_password.user[each.key].result
  is_admin    = false
}

resource "scaleway_rdb_privilege" "user" {
  for_each      = local.users
  instance_id   = scaleway_rdb_instance.this.id
  user_name     = scaleway_rdb_user.user[each.key].name
  database_name = scaleway_rdb_database.db[each.value.database].name
  permission    = each.value.permission

  lifecycle {
    ignore_changes = [permission]
  }
}

output "host" {
  value = scaleway_rdb_instance.this.private_network[0].ip
}

output "port" {
  value = scaleway_rdb_instance.this.private_network[0].port
}

output "replica_host" {
  value = var.read_replica ? scaleway_rdb_read_replica.mcp[0].private_network[0].ip : ""
}

output "ca_certificate" {
  value = scaleway_rdb_instance.this.certificate
}

output "credentials" {
  description = "role => {username, password}"
  sensitive   = true
  value = {
    for role, _ in local.users : role => {
      username = scaleway_rdb_user.user[role].name
      password = random_password.user[role].result
    }
  }
}

output "instance_admin" {
  sensitive = true
  value = {
    username = "instance_admin"
    password = random_password.instance_admin.result
  }
}
