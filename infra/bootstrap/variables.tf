variable "state_passphrase" {
  description = "Passphrase for OpenTofu state encryption (at least 16 characters)."
  type        = string
  sensitive   = true
}

variable "environments" {
  description = "Environments that get a project, a state bucket and IAM applications."
  type        = list(string)
  default     = ["production", "staging"]
}
