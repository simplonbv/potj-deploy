variable "project_id" {
  type = string
}

variable "region" {
  type    = string
  default = "nl-ams"
}

variable "lb_zone" {
  type = string
}

variable "lb_ip_ids" {
  description = "Reserved IPv4 and IPv6 of the load balancer (platform output)."
  type        = list(string)
}

variable "acme_email" {
  description = "Let's Encrypt account e-mail (expiry notices)."
  type        = string
}

variable "acme_server" {
  type    = string
  default = "https://acme-v02.api.letsencrypt.org/directory"
}

variable "metrics_push_url" {
  description = "Cockpit data source that Alloy pushes the metrics to (platform output)."
  type        = string
}

variable "logs_push_url" {
  description = "Cockpit data source that Fluent Bit pushes the logs of app_namespace to (platform output)."
  type        = string
}

variable "app_namespace" {
  type    = string
  default = "potj"
}

variable "chart_versions" {
  description = "Pinned add-on chart versions (the same as haven-container where it has them)."
  type = object({
    cert_manager     = string
    traefik          = string
    external_secrets = string
    loki             = string
    fluent_bit       = string
    alloy            = string
  })
  default = {
    cert_manager     = "v1.21.3"
    traefik          = "43.0.0"
    external_secrets = "2.15.0"
    loki             = "7.7.0"
    fluent_bit       = "0.59.0"
    alloy            = "1.16.0"
  }
}
