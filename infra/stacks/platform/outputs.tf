output "kubeconfig" {
  sensitive = true
  value     = module.kapsule.kubeconfig
}

output "kubeconfig_file" {
  sensitive = true
  value     = module.kapsule.kubeconfig_file
}

output "domain" {
  value = module.edge.domain
}

output "lb_ip_ids" {
  value = module.edge.lb_ip_ids
}

output "lb_zone" {
  value = var.zones[0]
}

output "smtp_host" {
  value = module.edge.smtp_host
}

output "registry_endpoint" {
  value = scaleway_registry_namespace.images.endpoint
}

output "private_network_cidr" {
  value = var.private_network_cidr
}

output "postgres" {
  value = {
    host         = module.postgres.host
    port         = module.postgres.port
    replica_host = module.postgres.replica_host
  }
}

output "secret_names" {
  value = setunion(module.secrets.names, [scaleway_secret.llm.name])
}

output "zone_name_servers" {
  description = "Staging only: delegate the subdomain zone to these name servers."
  value       = module.edge.zone_name_servers
}
