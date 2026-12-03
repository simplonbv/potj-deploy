# State in the environment's bucket (infra/bootstrap), encrypted.
terraform {
  required_version = ">= 1.11"

  backend "s3" {
    bucket                      = "potj-production-tfstate"
    key                         = "platform.tfstate"
    region                      = "nl-ams"
    endpoints                   = { s3 = "https://s3.nl-ams.scw.cloud" }
    use_path_style              = true
    use_lockfile                = true
    skip_credentials_validation = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
  }

  encryption {
    key_provider "pbkdf2" "main" {
      passphrase = var.state_passphrase
    }
    method "aes_gcm" "main" {
      keys = key_provider.pbkdf2.main
    }
    state {
      method   = method.aes_gcm.main
      enforced = true
    }
    plan {
      method   = method.aes_gcm.main
      enforced = true
    }
    remote_state_data_sources {
      default {
        method = method.aes_gcm.main
      }
    }
  }
}

variable "state_passphrase" {
  description = "State encryption passphrase of this environment (TF_VAR_state_passphrase)."
  type        = string
  sensitive   = true
}
