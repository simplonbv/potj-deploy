# The addons stage (docs/scaleway.md §2): what the charts expect from the
# cluster. Gateway API CRDs, cert-manager + Let's Encrypt ClusterIssuer,
# Traefik (GatewayClass traefik behind the reserved LB IPs), External
# Secrets Operator + ClusterSecretStore, Keycloak operator, Loki + Fluent
# Bit, Alloy, the Grafana dashboards, and the potj namespace. Providers are configured by the caller.

terraform {
  required_providers {
    scaleway      = { source = "scaleway/scaleway" }
    helm          = { source = "hashicorp/helm" }
    kubernetes    = { source = "hashicorp/kubernetes" }
    kubectl       = { source = "alekc/kubectl" }
    kustomization = { source = "kbst/kustomization" }
    grafana       = { source = "grafana/grafana" }
  }
}

locals {
  repo_root = abspath("${path.module}/../../..")
}

# --- Gateway API CRDs ---------------------------------------------------------

data "kustomization_build" "gateway_api" {
  path = "${local.repo_root}/platform/gateway-api"
}

resource "kustomization_resource" "gateway_api" {
  for_each = data.kustomization_build.gateway_api.ids
  manifest = data.kustomization_build.gateway_api.manifests[each.value]
}

# --- cert-manager ----------------------------------------------------------------

resource "helm_release" "cert_manager" {
  name             = "cert-manager"
  namespace        = "cert-manager"
  create_namespace = true
  repository       = "https://charts.jetstack.io"
  chart            = "cert-manager"
  version          = var.chart_versions.cert_manager
  values = [yamlencode({
    crds = { enabled = true, keep = true }
    config = {
      apiVersion = "controller.config.cert-manager.io/v1alpha1"
      kind       = "ControllerConfiguration"
      gatewayAPI = { enabled = true }
    }
  })]
  depends_on = [kustomization_resource.gateway_api]
}

# HTTP-01 through the installation's Gateway (potj-gateway's HTTP listener).
resource "kubectl_manifest" "letsencrypt" {
  yaml_body = yamlencode({
    apiVersion = "cert-manager.io/v1"
    kind       = "ClusterIssuer"
    metadata   = { name = "letsencrypt" }
    spec = {
      acme = {
        server              = var.acme_server
        email               = var.acme_email
        privateKeySecretRef = { name = "letsencrypt-account" }
        solvers = [{
          http01 = {
            gatewayHTTPRoute = {
              parentRefs = [{
                name        = "potj"
                namespace   = var.app_namespace
                kind        = "Gateway"
                sectionName = "http"
              }]
            }
          }
        }]
      }
    }
  })
  depends_on = [helm_release.cert_manager]
}

# --- Traefik -----------------------------------------------------------------------

resource "helm_release" "traefik" {
  name             = "traefik"
  namespace        = "traefik"
  create_namespace = true
  repository       = "https://traefik.github.io/charts"
  chart            = "traefik"
  version          = var.chart_versions.traefik
  values = [yamlencode({
    deployment          = { replicas = 2 }
    podDisruptionBudget = { enabled = true, minAvailable = 1 }
    topologySpreadConstraints = [{
      maxSkew           = 1
      topologyKey       = "topology.kubernetes.io/zone"
      whenUnsatisfiable = "ScheduleAnyway"
      labelSelector     = { matchLabels = { "app.kubernetes.io/name" = "traefik" } }
    }]
    ingressClass = { enabled = false }
    providers = {
      kubernetesIngress = { enabled = false }
      kubernetesCRD     = { enabled = false }
      # Gateway listeners use the entrypoint ports: 8000 (web), 8443 (websecure).
      kubernetesGateway = { enabled = true }
    }
    gatewayClass = { enabled = true, name = "traefik" }
    gateway      = { enabled = false }
    service = {
      annotations = {
        "service.beta.kubernetes.io/scw-loadbalancer-zone"              = var.lb_zone
        "service.beta.kubernetes.io/scw-loadbalancer-type"              = "LB-S"
        "service.beta.kubernetes.io/scw-loadbalancer-ip-ids"            = join(",", var.lb_ip_ids)
        "service.beta.kubernetes.io/scw-loadbalancer-flexible-ip-types" = "ipv4,ipv6"
      }
      spec = { type = "LoadBalancer", ipFamilyPolicy = "PreferDualStack" }
    }
  })]
  depends_on = [kustomization_resource.gateway_api]
}

# --- External Secrets Operator -------------------------------------------------

resource "helm_release" "external_secrets" {
  name             = "external-secrets"
  namespace        = "external-secrets"
  create_namespace = true
  repository       = "https://charts.external-secrets.io"
  chart            = "external-secrets"
  version          = var.chart_versions.external_secrets
  values           = [yamlencode({ installCRDs = true })]
}

# The ESO API key, written by infra/bootstrap into Secret Manager.
data "scaleway_secret_version" "eso" {
  secret_name = "eso-credentials"
  project_id  = var.project_id
  revision    = "latest_enabled"
}

resource "kubernetes_secret_v1" "eso" {
  metadata {
    name      = "scaleway-credentials"
    namespace = helm_release.external_secrets.namespace
  }
  data = {
    access-key = jsondecode(base64decode(data.scaleway_secret_version.eso.data)).access_key
    secret-key = jsondecode(base64decode(data.scaleway_secret_version.eso.data)).secret_key
  }
}

resource "kubectl_manifest" "secret_store" {
  yaml_body = yamlencode({
    apiVersion = "external-secrets.io/v1"
    kind       = "ClusterSecretStore"
    metadata   = { name = "scaleway" }
    spec = {
      provider = {
        scaleway = {
          region    = var.region
          projectId = var.project_id
          accessKey = { secretRef = { name = "scaleway-credentials", namespace = "external-secrets", key = "access-key" } }
          secretKey = { secretRef = { name = "scaleway-credentials", namespace = "external-secrets", key = "secret-key" } }
        }
      }
    }
  })
  depends_on = [helm_release.external_secrets, kubernetes_secret_v1.eso]
}

# --- Keycloak operator (vendored manifests, as platform/keycloak-operator/install.sh) ---

resource "kubernetes_namespace_v1" "keycloak_operator" {
  metadata {
    name = "keycloak-operator"
  }
}

data "kustomization_build" "keycloak_operator" {
  path = "${local.repo_root}/platform/keycloak-operator"
}

resource "kustomization_resource" "keycloak_operator_crds" {
  for_each = data.kustomization_build.keycloak_operator.ids_prio[0]
  manifest = data.kustomization_build.keycloak_operator.manifests[each.value]
}

resource "kustomization_resource" "keycloak_operator" {
  for_each   = setunion(data.kustomization_build.keycloak_operator.ids_prio[1], data.kustomization_build.keycloak_operator.ids_prio[2])
  manifest   = data.kustomization_build.keycloak_operator.manifests[each.value]
  depends_on = [kubernetes_namespace_v1.keycloak_operator, kustomization_resource.keycloak_operator_crds]
}

# --- Logs: Loki + Fluent Bit (Haven "log aggregation"), and the app's logs to Cockpit ---

resource "helm_release" "loki" {
  name             = "loki"
  namespace        = "logging"
  create_namespace = true
  repository       = "https://grafana.github.io/helm-charts"
  chart            = "loki"
  version          = var.chart_versions.loki
  values = [yamlencode({
    fullnameOverride = "loki"
    deploymentMode   = "SingleBinary"
    loki = {
      auth_enabled = false
      commonConfig = { replication_factor = 1 }
      storage      = { type = "filesystem" }
      schemaConfig = {
        configs = [{
          from         = "2024-04-01"
          store        = "tsdb"
          object_store = "filesystem"
          schema       = "v13"
          index        = { prefix = "index_", period = "24h" }
        }]
      }
      limits_config = { retention_period = "336h" }
      compactor     = { retention_enabled = true, delete_request_store = "filesystem" }
    }
    singleBinary = {
      replicas    = 1
      persistence = { enabled = true, size = "10Gi", accessModes = ["ReadWriteOnce"] }
    }
    read         = { replicas = 0 }
    write        = { replicas = 0 }
    backend      = { replicas = 0 }
    gateway      = { enabled = false }
    chunksCache  = { enabled = false }
    resultsCache = { enabled = false }
    lokiCanary   = { enabled = false }
    test         = { enabled = false }
    minio        = { enabled = false }
    ruler        = { enabled = false }
  })]
}

# Also to Cockpit: only the application's namespace, as each GB costs money.
locals {
  # https://<id>.logs.cockpit.<region>.scw.cloud/loki/api/v1/push
  cockpit_logs = regex("^https://(?P<host>[^/]+)(?P<uri>/.*)$", var.logs_push_url)
}

resource "kubectl_manifest" "cockpit_logs_token" {
  yaml_body = yamlencode({
    apiVersion = "external-secrets.io/v1"
    kind       = "ExternalSecret"
    metadata   = { name = "cockpit-logs-token", namespace = helm_release.loki.namespace }
    spec = {
      refreshInterval = "1h"
      secretStoreRef  = { kind = "ClusterSecretStore", name = "scaleway" }
      target          = { name = "cockpit-logs-token", creationPolicy = "Owner" }
      data            = [{ secretKey = "token", remoteRef = { key = "name:cockpit-logs-token" } }]
    }
  })
  wait_for_rollout = false
  depends_on       = [kubectl_manifest.secret_store]
}

# Labels named namespace, pod and container: Loki also takes service_name
# from container, so Grafana shows each application as a service of its own.
resource "helm_release" "fluent_bit" {
  name       = "fluent-bit"
  namespace  = helm_release.loki.namespace
  repository = "https://fluent.github.io/helm-charts"
  chart      = "fluent-bit"
  version    = var.chart_versions.fluent_bit
  values = [yamlencode({
    fullnameOverride = "fluent-bit"
    tolerations      = [{ operator = "Exists" }]
    # Read when Fluent Bit starts: a new token needs a restart of the DaemonSet.
    env = [{
      name      = "COCKPIT_LOGS_TOKEN"
      valueFrom = { secretKeyRef = { name = "cockpit-logs-token", key = "token" } }
    }]
    config = {
      outputs = <<-EOT
        [OUTPUT]
            Name                   loki
            Match                  kube.*
            Host                   loki
            Port                   3100
            labels                 job=fluent-bit, namespace=$kubernetes['namespace_name'], pod=$kubernetes['pod_name'], container=$kubernetes['container_name']
            remove_keys            kubernetes,stream
            auto_kubernetes_labels off
            line_format            json

        # The tag ends in <pod>_<namespace>_<container>-<id>.log.
        [OUTPUT]
            Name                   loki
            Match_Regex            ^kube\.var\.log\.containers\.[^_]+_${var.app_namespace}_
            Host                   ${local.cockpit_logs.host}
            Port                   443
            tls                    on
            tls.verify             on
            uri                    ${local.cockpit_logs.uri}
            bearer_token           $${COCKPIT_LOGS_TOKEN}
            compress               gzip
            Retry_Limit            10
            labels                 job=fluent-bit, namespace=$kubernetes['namespace_name'], pod=$kubernetes['pod_name'], container=$kubernetes['container_name']
            remove_keys            kubernetes,stream
            auto_kubernetes_labels off
            line_format            json
      EOT
    }
  })]
  depends_on = [kubectl_manifest.cockpit_logs_token]
}

# --- Metrics: Alloy scrapes gomcp and pushes to Cockpit ---------------------------

locals {
  alloy_config = templatefile("${path.module}/metrics.alloy", {
    app_namespace = var.app_namespace
    push_url      = var.metrics_push_url
  })
}

resource "kubernetes_namespace_v1" "monitoring" {
  metadata {
    name = "monitoring"
    labels = {
      "pod-security.kubernetes.io/enforce" = "restricted"
      "pod-security.kubernetes.io/warn"    = "restricted"
      "pod-security.kubernetes.io/audit"   = "restricted"
    }
  }
}

resource "kubectl_manifest" "cockpit_token" {
  yaml_body = yamlencode({
    apiVersion = "external-secrets.io/v1"
    kind       = "ExternalSecret"
    metadata   = { name = "cockpit-token", namespace = kubernetes_namespace_v1.monitoring.metadata[0].name }
    spec = {
      refreshInterval = "1h"
      secretStoreRef  = { kind = "ClusterSecretStore", name = "scaleway" }
      target          = { name = "cockpit-token", creationPolicy = "Owner" }
      data            = [{ secretKey = "token", remoteRef = { key = "name:cockpit-push-token" } }]
    }
  })
  wait_for_rollout = false
  depends_on       = [kubectl_manifest.secret_store]
}

resource "helm_release" "alloy" {
  name       = "alloy"
  namespace  = kubernetes_namespace_v1.monitoring.metadata[0].name
  repository = "https://grafana.github.io/helm-charts"
  chart      = "alloy"
  version    = var.chart_versions.alloy
  values = [yamlencode({
    crds = { create = false }
    # One replica: two would push every sample twice.
    controller = {
      type     = "deployment"
      replicas = 1
      volumes = {
        extra = [
          { name = "data", emptyDir = {} },
          { name = "cockpit-token", secret = { secretName = "cockpit-token" } },
        ]
      }
    }
    # Without the sidecar the chart restarts Alloy when its configuration changes.
    configReloader = { enabled = false }
    global = {
      podSecurityContext = {
        runAsNonRoot   = true
        runAsUser      = 473
        runAsGroup     = 473
        fsGroup        = 473
        seccompProfile = { type = "RuntimeDefault" }
      }
    }
    alloy = {
      configMap       = { content = local.alloy_config }
      storagePath     = "/var/lib/alloy/data"
      enableReporting = false
      securityContext = {
        allowPrivilegeEscalation = false
        readOnlyRootFilesystem   = true
        capabilities             = { drop = ["ALL"] }
      }
      resources = {
        requests = { cpu = "20m", memory = "128Mi" }
        limits   = { memory = "256Mi" }
      }
      mounts = {
        extra = [
          { name = "data", mountPath = "/var/lib/alloy/data" },
          { name = "cockpit-token", mountPath = "/etc/cockpit", readOnly = true },
        ]
      }
    }
    # Only finding the pods of the application namespace.
    rbac = {
      namespaces = [var.app_namespace]
      rules      = [{ apiGroups = [""], resources = ["pods"], verbs = ["get", "list", "watch"] }]
    }
    # Nothing needs to reach Alloy, other than the kubelet's probe.
    service       = { enabled = false }
    networkPolicy = { enabled = true, policyTypes = ["Ingress"], ingress = [] }
  })]
  depends_on = [kubectl_manifest.cockpit_token, kubernetes_namespace_v1.app]
}

# --- Dashboards in Cockpit's Grafana ----------------------------------------------

resource "grafana_folder" "potj" {
  uid   = "potj"
  title = "Prompts on the Job"
}

resource "grafana_dashboard" "this" {
  for_each    = fileset("${path.module}/dashboards", "*.json")
  folder      = grafana_folder.potj.uid
  config_json = file("${path.module}/dashboards/${each.key}")
  # Git is the source: replace what was changed in Grafana.
  overwrite = true
}

# --- The application namespace ---------------------------------------------------

resource "kubernetes_namespace_v1" "app" {
  metadata {
    name = var.app_namespace
    labels = {
      "pod-security.kubernetes.io/enforce" = "restricted"
      "pod-security.kubernetes.io/warn"    = "restricted"
      "pod-security.kubernetes.io/audit"   = "restricted"
    }
  }
}
