# Production, MVP profile (docs/scaleway.md §13.1). project_id comes from
# `tofu output project_ids` in infra/bootstrap.
project_id = "00000000-0000-0000-0000-000000000000"

settings = {
  dns_zone              = "promptsonthejob.nl"
  kubernetes_version    = "1.36"
  control_plane_type    = "kapsule"       # full profile: kapsule-dedicated-4
  node_type             = "BASIC3-X2C-8G" # full profile: POP2-2C-8G
  pool_min_size         = 1
  pool_max_size         = 2
  postgres_node_type    = "DB-PLAY2-NANO" # full profile: DB-PRO2-XXS
  postgres_ha           = false           # full profile: true
  postgres_read_replica = false           # full profile: true
  tem_domain            = true
  protect_secrets       = true
  # Secret Manager secrets for municipality IdP client secrets; must match
  # clientSecretRef.name in environments/production/municipalities.yaml.
  idp_secret_names = []
}
