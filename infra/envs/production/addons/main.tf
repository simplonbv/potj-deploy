terraform {
  required_providers {
    scaleway      = { source = "scaleway/scaleway", version = "~> 2.94" }
    helm          = { source = "hashicorp/helm", version = "~> 3.3" }
    kubernetes    = { source = "hashicorp/kubernetes", version = "~> 3.6" }
    kubectl       = { source = "alekc/kubectl", version = "~> 3.0" }
    kustomization = { source = "kbst/kustomization", version = "~> 0.9" }
  }
}

variable "acme_email" {
  type = string
}

data "terraform_remote_state" "platform" {
  backend = "s3"
  config = {
    bucket                      = "potj-production-tfstate"
    key                         = "platform.tfstate"
    region                      = "nl-ams"
    endpoints                   = { s3 = "https://s3.nl-ams.scw.cloud" }
    use_path_style              = true
    skip_credentials_validation = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
  }
}

locals {
  platform = data.terraform_remote_state.platform.outputs
  kube     = local.platform.kubeconfig
}

provider "scaleway" {
  project_id = local.platform.project_id
  region     = "nl-ams"
  zone       = "nl-ams-1"
}

provider "kubernetes" {
  host                   = local.kube.host
  token                  = local.kube.token
  cluster_ca_certificate = base64decode(local.kube.cluster_ca_certificate)
}

provider "helm" {
  kubernetes = {
    host                   = local.kube.host
    token                  = local.kube.token
    cluster_ca_certificate = base64decode(local.kube.cluster_ca_certificate)
  }
}

provider "kubectl" {
  host                   = local.kube.host
  token                  = local.kube.token
  cluster_ca_certificate = base64decode(local.kube.cluster_ca_certificate)
  load_config_file       = false
}

provider "kustomization" {
  kubeconfig_raw = local.platform.kubeconfig_file
}

module "addons" {
  source           = "../../../stacks/addons"
  project_id       = local.platform.project_id
  lb_zone          = local.platform.lb_zone
  lb_ip_ids        = local.platform.lb_ip_ids
  acme_email       = var.acme_email
  metrics_push_url = local.platform.metrics_push_url
}
