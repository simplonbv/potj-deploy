# Staging on demand (docs/scaleway.md §13.2): applied before a risky change,
# destroyed afterwards. Same MVP profile as production.
project_id = "7bb6ac8e-dbd2-400e-8ba9-de1210ca9ad8"

settings = {
  kubernetes_version = "1.37"
  dns_zone           = "promptsonthejob.dev"
  tem_domain         = true
  # Destroyed after each test: nothing to protect.
  protect_secrets  = false
  idp_secret_names = ["idp-simplon"]
}
