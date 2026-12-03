# Public entry: reserved load balancer IPs, DNS records, Transactional
# Email domain (docs/scaleway.md §4.3, §8).

terraform {
  required_providers {
    scaleway = { source = "scaleway/scaleway" }
  }
}

variable "dns_zone" {
  description = "The Scaleway DNS zone, e.g. promptsonthejob.nl."
  type        = string
}

variable "subdomain" {
  description = "\"\" for production. E.g. \"staging\": a zone staging.<dns_zone> in this project (delegate it from the parent zone, README)."
  type        = string
  default     = ""
}

variable "hosts" {
  type    = list(string)
  default = ["www", "mcp", "auth"]
}

variable "apex" {
  description = "Also point the apex (or the subdomain itself) at the load balancer (redirected to www by potj-gateway)."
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
  domain = var.subdomain == "" ? var.dns_zone : "${var.subdomain}.${var.dns_zone}"
  zone   = local.domain
  names = merge(
    { for h in var.hosts : h => h },
    var.apex ? { apex = "" } : {},
  )
}

# A staging environment lives in its own project, so it gets its own zone.
resource "scaleway_domain_zone" "sub" {
  count     = var.subdomain == "" ? 0 : 1
  domain    = var.dns_zone
  subdomain = var.subdomain
}

resource "scaleway_lb_ip" "v4" {
  zone = var.lb_zone
}

resource "scaleway_lb_ip" "v6" {
  zone    = var.lb_zone
  is_ipv6 = true
}

resource "scaleway_domain_record" "a" {
  for_each   = local.names
  dns_zone   = local.zone
  name       = each.value
  type       = "A"
  data       = scaleway_lb_ip.v4.ip_address
  ttl        = 300
  depends_on = [scaleway_domain_zone.sub]
}

resource "scaleway_domain_record" "aaaa" {
  for_each   = local.names
  dns_zone   = local.zone
  name       = each.value
  type       = "AAAA"
  data       = scaleway_lb_ip.v6.ip_address
  ttl        = 300
  depends_on = [scaleway_domain_zone.sub]
}

# Let's Encrypt only: no other CA may issue for this domain.
resource "scaleway_domain_record" "caa" {
  count    = var.subdomain == "" ? 1 : 0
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
  name       = local.domain
  accept_tos = true
  autoconfig = true
}

output "domain" {
  description = "The chart's `domain` value."
  value       = local.domain
}

output "lb_ip_ids" {
  description = "For the scw-loadbalancer-ip-ids annotation."
  value       = [scaleway_lb_ip.v4.id, scaleway_lb_ip.v6.id]
}

output "lb_ipv4" {
  value = scaleway_lb_ip.v4.ip_address
}

output "zone_name_servers" {
  description = "For the NS delegation of a subdomain zone in the parent zone."
  value       = var.subdomain == "" ? [] : scaleway_domain_zone.sub[0].ns
}

output "smtp_host" {
  value = var.tem_domain ? scaleway_tem_domain.mail[0].smtp_host : "smtp.tem.scaleway.com"
}
