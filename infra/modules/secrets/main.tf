# Secret Manager secrets (docs/scaleway.md §9). Each secret holds the data
# of one Kubernetes Secret, usually as JSON; External Secrets Operator
# copies them into the cluster (stacks/apps).

terraform {
  required_providers {
    scaleway = { source = "scaleway/scaleway" }
  }
}

variable "secrets" {
  description = "name => value (a JSON document or a raw string)."
  type        = map(string)
  sensitive   = true
}

variable "names" {
  description = "The keys of var.secrets (not sensitive, so they can drive for_each)."
  type        = set(string)
}

variable "protected" {
  description = "Secrets that Scaleway refuses to delete (KIK_OS_SECRET_KEY: losing it makes stored OIDC credentials unreadable)."
  type        = set(string)
  default     = []
}

variable "empty" {
  description = "Secrets created without a version; a person writes the value (IdP client secrets)."
  type        = set(string)
  default     = []
}

resource "scaleway_secret" "this" {
  for_each  = setunion(var.names, var.empty)
  name      = each.key
  path      = "/potj"
  protected = contains(var.protected, each.key)
}

resource "scaleway_secret_version" "this" {
  for_each  = var.names
  secret_id = scaleway_secret.this[each.key].id
  data      = var.secrets[each.key]
}

output "names" {
  value = setunion(var.names, var.empty)
}
