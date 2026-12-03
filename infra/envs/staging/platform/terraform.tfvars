# Staging on demand (docs/scaleway.md §13.2): applied before a risky change,
# destroyed afterwards. Same MVP profile as production.
project_id = "00000000-0000-0000-0000-000000000000"

settings = {
  kubernetes_version = "1.36"
  dns_zone           = "promptsonthejob.dev"
  tem_domain         = true
  # Destroyed after each test: nothing to protect.
  protect_secrets  = false
  idp_secret_names = []
}
