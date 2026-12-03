output "project_ids" {
  description = "Scaleway project per environment (terraform.tfvars of the stages)."
  value       = { for env, p in scaleway_account_project.env : env => p.id }
}

output "state_buckets" {
  value = { for env, b in scaleway_object_bucket.state : env => b.name }
}

output "ci_credentials" {
  description = "Copy into the GitHub environment as SCW_ACCESS_KEY / SCW_SECRET_KEY."
  sensitive   = true
  value = {
    for env in var.environments : env => {
      access_key = scaleway_iam_api_key.app["${env}-ci"].access_key
      secret_key = scaleway_iam_api_key.app["${env}-ci"].secret_key
    }
  }
}
