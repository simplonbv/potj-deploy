# Public entry: reserved load balancer IPs, DNS records, Transactional
# Email domain (docs/scaleway.md §4.3, §8).

terraform {
  required_providers {
    scaleway = { source = "scaleway/scaleway" }
  }
}

variable "dns_zone" {
  description = "The environment's domain, a zone in this project's Scaleway DNS (promptsonthejob.nl, promptsonthejob.dev)."
  type        = string
}

variable "hosts" {
  type    = list(string)
  default = ["www", "mcp", "auth"]
}

variable "apex" {
  description = "Also point the apex at the load balancer (redirected to www by potj-gateway)."
  type        = bool
  default     = true
}

variable "lb_zone" {
  type = string
}

variable "tem_domain" {
  description = "Create the Transactional Email domain for local.domain."
  type        = bool
  default     = false
}

locals {
  names = merge(
    { for h in var.hosts : h => h },
    var.apex ? { apex = "" } : {},
  )
}

resource "scaleway_lb_ip" "v4" {
  zone = var.lb_zone
}

resource "scaleway_lb_ip" "v6" {
  zone    = var.lb_zone
  is_ipv6 = true
}

resource "scaleway_domain_record" "a" {
  for_each = local.names
  dns_zone = var.dns_zone
  name     = each.value
  type     = "A"
  data     = scaleway_lb_ip.v4.ip_address
  ttl      = 300
}

resource "scaleway_domain_record" "aaaa" {
  for_each = local.names
  dns_zone = var.dns_zone
  name     = each.value
  type     = "AAAA"
  data     = scaleway_lb_ip.v6.ip_address
  ttl      = 300
}

# Let's Encrypt only: no other CA may issue for this domain.
resource "scaleway_domain_record" "caa" {
  dns_zone = var.dns_zone
  name     = ""
  type     = "CAA"
  data     = "0 issue \"letsencrypt.org\""
  ttl      = 3600
}

# TEM is in fr-par only. autoconfig lets TEM write its SPF, DKIM, DMARC
# and MX records into the Scaleway zone.
resource "scaleway_tem_domain" "mail" {
  count      = var.tem_domain ? 1 : 0
  region     = "fr-par"
  name       = var.dns_zone
  accept_tos = true
  autoconfig = true
}

output "domain" {
  description = "The chart's `domain` value."
  value       = var.dns_zone
}

output "lb_ip_ids" {
  # The annotation takes bare UUIDs; the provider IDs are "<zone>/<uuid>".
  description = "For the scw-loadbalancer-ip-ids annotation."
  value       = [for ip in [scaleway_lb_ip.v4, scaleway_lb_ip.v6] : element(split("/", ip.id), 1)]
}

output "lb_ipv4" {
  value = scaleway_lb_ip.v4.ip_address
}

output "smtp_host" {
  value = var.tem_domain ? scaleway_tem_domain.mail[0].smtp_host : "smtp.tem.scaleway.com"
}
