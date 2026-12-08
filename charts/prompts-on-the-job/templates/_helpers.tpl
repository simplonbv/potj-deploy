{{/* ------------------------------------------------------------------ names */}}
{{- define "potj.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 40 | trimSuffix "-" }}
{{- else }}
{{- .Release.Name | trunc 40 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{- define "potj.selectorLabels" -}}
app.kubernetes.io/name: {{ default .Chart.Name .Values.nameOverride | quote }}
app.kubernetes.io/instance: {{ .Release.Name | quote }}
{{- end }}

{{- define "potj.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | quote }}
{{ include "potj.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service | quote }}
app.kubernetes.io/part-of: prompts-on-the-job
{{- end }}

{{/* Labels of one component. Args: ctx, component. */}}
{{- define "potj.componentLabels" -}}
{{ include "potj.labels" .ctx }}
app.kubernetes.io/component: {{ .component }}
{{- end }}

{{- define "potj.componentSelector" -}}
{{ include "potj.selectorLabels" .ctx }}
app.kubernetes.io/component: {{ .component }}
{{- end }}

{{/* ------------------------------------------------------------------ URLs */}}
{{- define "potj.portSuffix" -}}
{{- if and .Values.externalPort (ne (int .Values.externalPort) 443) }}:{{ .Values.externalPort }}{{ end }}
{{- end }}

{{- define "potj.wwwHost" -}}
{{- printf "%s.%s" .Values.hosts.www .Values.domain }}
{{- end }}

{{- define "potj.mcpHost" -}}
{{- printf "%s.%s" .Values.hosts.mcp .Values.domain }}
{{- end }}

{{- define "potj.wwwUrl" -}}
{{- printf "https://%s%s" (include "potj.wwwHost" .) (include "potj.portSuffix" .) }}
{{- end }}

{{- define "potj.mcpUrl" -}}
{{- printf "https://%s%s/" (include "potj.mcpHost" .) (include "potj.portSuffix" .) }}
{{- end }}

{{- define "potj.issuer" -}}
{{- .Values.oidc.issuer | default (printf "https://%s.%s%s/realms/%s" .Values.oidc.authHost .Values.domain (include "potj.portSuffix" .) .Values.oidc.realm) }}
{{- end }}

{{/* ------------------------------------------------------------------ images */}}
{{- define "potj.serverImage" -}}
{{- printf "%s:%s" .Values.image.server.repository (.Values.image.tag | default .Chart.AppVersion) }}
{{- end }}

{{- define "potj.assetsImage" -}}
{{- printf "%s:%s" .Values.image.assets.repository (.Values.image.tag | default .Chart.AppVersion) }}
{{- end }}

{{- define "potj.embeddingsImage" -}}
{{- printf "%s:%s" .Values.image.embeddings.repository (.Values.image.tag | default .Chart.AppVersion) }}
{{- end }}

{{- define "potj.mcpImage" -}}
{{- printf "%s:%s" .Values.mcp.image.repository (.Values.mcp.image.tag | default .Chart.AppVersion) }}
{{- end }}

{{- define "potj.utilImage" -}}
{{- printf "%s:%s" .Values.utilImage.repository .Values.utilImage.tag }}
{{- end }}

{{/* ------------------------------------------------------------------ secrets */}}
{{- define "potj.webSecret" -}}
{{- .Values.secrets.existingSecret | default (printf "%s-web" (include "potj.fullname" .)) }}
{{- end }}

{{- define "potj.valkeySecret" -}}
{{- .Values.valkey.existingSecret | default (printf "%s-valkey" (include "potj.fullname" .)) }}
{{- end }}

{{/*
An explicit value, else the value in the existing Secret, else a random one
(length > 0) or "". Args: ctx, name, key, value, length.
*/}}
{{- define "potj.secretValue" -}}
{{- if .value }}
{{- .value }}
{{- else }}
{{- $existing := lookup "v1" "Secret" .ctx.Release.Namespace .name }}
{{- if and $existing (hasKey ($existing.data | default dict) .key) }}
{{- index $existing.data .key | b64dec }}
{{- else if gt (int .length) 0 }}
{{- randAlphaNum (int .length) }}
{{- end }}
{{- end }}
{{- end }}

{{/* ------------------------------------------------------------------ database */}}
{{- define "potj.dbCluster" -}}
{{- printf "%s-db" (include "potj.fullname" .) }}
{{- end }}

{{- define "potj.dbHostPrimary" -}}
{{- if eq .Values.postgresql.mode "cnpg" }}
{{- printf "%s-rw" (include "potj.dbCluster" .) }}
{{- else }}
{{- .Values.postgresql.external.host }}
{{- end }}
{{- end }}

{{- define "potj.dbHostMcp" -}}
{{- if eq .Values.mcp.database.target "primary" }}
{{- include "potj.dbHostPrimary" . }}
{{- else if eq .Values.postgresql.mode "cnpg" }}
{{- printf "%s-ro" (include "potj.dbCluster" .) }}
{{- else }}
{{- .Values.postgresql.external.replicaHost }}
{{- end }}
{{- end }}

{{- define "potj.dbPort" -}}
{{- if eq .Values.postgresql.mode "cnpg" }}5432{{ else }}{{ .Values.postgresql.external.port }}{{ end }}
{{- end }}

{{- define "potj.sslmode" -}}
{{- if eq .Values.postgresql.mode "cnpg" }}{{ .Values.postgresql.cnpg.sslmode }}{{ else }}{{ .Values.postgresql.external.sslmode }}{{ end }}
{{- end }}

{{- define "potj.dbCaFile" -}}
{{- if and (eq .Values.postgresql.mode "external") .Values.postgresql.external.caSecret }}/etc/potj/db-ca/ca.crt{{ end }}
{{- end }}

{{/* Secret (username/password) of a role: admin, app or mcp. Args: ctx, role. */}}
{{- define "potj.roleSecret" -}}
{{- $v := .ctx.Values.postgresql }}
{{- if eq $v.mode "cnpg" }}
{{- printf "%s-db-%s" (include "potj.fullname" .ctx) .role }}
{{- else }}
{{- index $v.external (printf "%sUserSecret" .role) }}
{{- end }}
{{- end }}

{{/* Secret used by db-init: the CNPG superuser, or the admin role. */}}
{{- define "potj.superuserSecret" -}}
{{- if eq .Values.postgresql.mode "cnpg" }}
{{- printf "%s-superuser" (include "potj.dbCluster" .) }}
{{- else }}
{{- include "potj.roleSecret" (dict "ctx" . "role" "admin") }}
{{- end }}
{{- end }}

{{/* KIK_DATABASE_* for one role. Args: ctx, role, host. */}}
{{- define "potj.dbEnv" -}}
- name: KIK_DATABASE_NAME
  value: {{ .ctx.Values.postgresql.database | quote }}
- name: KIK_DATABASE_HOST
  value: {{ .host | quote }}
- name: KIK_DATABASE_PORT
  value: {{ include "potj.dbPort" .ctx | quote }}
- name: KIK_DATABASE_USER
  valueFrom:
    secretKeyRef:
      name: {{ include "potj.roleSecret" (dict "ctx" .ctx "role" .role) }}
      key: username
- name: KIK_DATABASE_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ include "potj.roleSecret" (dict "ctx" .ctx "role" .role) }}
      key: password
- name: PGSSLMODE
  value: {{ include "potj.sslmode" .ctx | quote }}
{{- with include "potj.dbCaFile" .ctx }}
- name: PGSSLROOTCERT
  value: {{ . | quote }}
{{- end }}
{{- end }}

{{/* ------------------------------------------------------------------ env */}}
{{/* Settings shared by every container running the server image. */}}
{{- define "potj.serverBaseEnv" -}}
- name: HOST
  value: {{ include "potj.wwwHost" . | quote }}
- name: ORIGIN
  value: {{ include "potj.wwwUrl" . | quote }}
# The image's uv must not try to sync or cache on the read-only root.
- name: UV_NO_SYNC
  value: "1"
- name: UV_CACHE_DIR
  value: /tmp/uv-cache
{{- end }}

{{/* Full web environment (web pods, wait-migrations in web, setup Job). */}}
{{- define "potj.webEnv" -}}
{{ include "potj.serverBaseEnv" . }}
{{- range $k, $v := .Values.web.config }}
{{- if ne (toString $v) "" }}
- name: {{ $k }}
  value: {{ $v | toString | quote }}
{{- end }}
{{- end }}
{{- $secret := include "potj.webSecret" . }}
- name: KIK_SECRET_KEY
  valueFrom:
    secretKeyRef: {name: {{ $secret }}, key: KIK_SECRET_KEY}
- name: KIK_OS_SECRET_KEY
  valueFrom:
    secretKeyRef: {name: {{ $secret }}, key: KIK_OS_SECRET_KEY}
- name: KIK_ADMIN_PASSWORD
  valueFrom:
    secretKeyRef: {name: {{ $secret }}, key: KIK_ADMIN_PASSWORD}
- name: KIK_LLM_API_KEY
  valueFrom:
    secretKeyRef: {name: {{ $secret }}, key: KIK_LLM_API_KEY, optional: true}
- name: KIK_EMAIL_PASSWORD
  valueFrom:
    secretKeyRef: {name: {{ $secret }}, key: KIK_EMAIL_PASSWORD, optional: true}
- name: VALKEY_PASSWORD
  valueFrom:
    secretKeyRef: {name: {{ include "potj.valkeySecret" . }}, key: password}
- name: KIK_REDIS_URL
  value: {{ printf "redis://:$(VALKEY_PASSWORD)@%s-valkey:6379/0" (include "potj.fullname" .) | quote }}
{{- if .Values.embeddings.enabled }}
- name: PROMPTS_EMBEDDING_URL
  value: {{ printf "http://%s-embeddings:8080" (include "potj.fullname" .) | quote }}
{{- end }}
# Hubs come only from the municipality list (plan §4.7).
- name: KIK_OIDC_CREATE_HUBS
  value: "no"
{{- if .Values.oidc.enabled }}
- name: KIK_REQUIRE_OIDC
  value: "yes"
- name: OIDC_ISSUER
  value: {{ include "potj.issuer" . | quote }}
- name: OIDC_CLIENT_ID
  value: {{ .Values.oidc.clientId | quote }}
- name: OIDC_CLIENT_SECRET
  valueFrom:
    secretKeyRef:
      name: {{ .Values.oidc.clientSecret.secretName }}
      key: {{ .Values.oidc.clientSecret.key }}
{{- end }}
{{- include "potj.caEnv" . }}
{{- with .Values.web.extraEnv }}
{{ toYaml . }}
{{- end }}
{{- end }}

{{/* ------------------------------------------------------------------ extra CA */}}
{{- define "potj.caEnv" -}}
{{- if .Values.extraCA.secretName }}
- name: SSL_CERT_FILE
  value: /etc/potj/ca/ca-bundle.crt
- name: REQUESTS_CA_BUNDLE
  value: /etc/potj/ca/ca-bundle.crt
{{- end }}
{{- end }}

{{- define "potj.caInitContainer" -}}
{{- if .Values.extraCA.secretName }}
- name: ca-bundle
  image: {{ include "potj.utilImage" . }}
  imagePullPolicy: {{ .Values.utilImage.pullPolicy }}
  command:
    - sh
    - -c
    - cat /etc/ssl/certs/ca-certificates.crt /extra-ca/ca.crt > /etc/potj/ca/ca-bundle.crt
  securityContext:
    {{- toYaml .Values.containerSecurityContext | nindent 4 }}
    runAsUser: 65534
    runAsGroup: 65534
  resources:
    requests: {cpu: 10m, memory: 16Mi}
    limits: {memory: 32Mi}
  volumeMounts:
    - name: extra-ca
      mountPath: /extra-ca
      readOnly: true
    - name: ca-bundle
      mountPath: /etc/potj/ca
{{- end }}
{{- end }}

{{- define "potj.caVolumeMounts" -}}
{{- if .Values.extraCA.secretName }}
- name: ca-bundle
  mountPath: /etc/potj/ca
  readOnly: true
{{- end }}
{{- if include "potj.dbCaFile" . }}
- name: db-ca
  mountPath: /etc/potj/db-ca
  readOnly: true
{{- end }}
{{- end }}

{{- define "potj.caVolumes" -}}
{{- if .Values.extraCA.secretName }}
- name: extra-ca
  secret:
    secretName: {{ .Values.extraCA.secretName }}
    items:
      - key: {{ .Values.extraCA.key }}
        path: ca.crt
- name: ca-bundle
  emptyDir:
    sizeLimit: 2Mi
{{- end }}
{{- if include "potj.dbCaFile" . }}
- name: db-ca
  secret:
    secretName: {{ .Values.postgresql.external.caSecret }}
{{- end }}
{{- end }}

{{/* wait-migrations init container. Args: ctx, role, host, env (extra). */}}
{{- define "potj.waitMigrations" -}}
- name: wait-migrations
  image: {{ include "potj.serverImage" .ctx }}
  imagePullPolicy: {{ .ctx.Values.image.pullPolicy }}
  args: [wait-migrations]
  env:
    {{- .env | nindent 4 }}
    {{- include "potj.dbEnv" (dict "ctx" .ctx "role" .role "host" .host) | nindent 4 }}
  securityContext:
    {{- toYaml .ctx.Values.containerSecurityContext | nindent 4 }}
  resources:
    requests: {cpu: 50m, memory: 192Mi}
    limits: {memory: 512Mi}
  volumeMounts:
    - name: tmp
      mountPath: /tmp
    # KIK_DATA_DIR must exist; nothing is written there by the check.
    - name: data-scratch
      mountPath: /srv/data
    {{- include "potj.caVolumeMounts" .ctx | nindent 4 }}
{{- end }}

{{/* Pod-level settings shared by all pods. */}}
{{- define "potj.podCommon" -}}
{{- with .Values.imagePullSecrets }}
imagePullSecrets:
  {{- toYaml . | nindent 2 }}
{{- end }}
automountServiceAccountToken: false
{{- end }}

{{/* ------------------------------------------------------------------ NetworkPolicy */}}
{{- define "potj.np.peer" -}}
- podSelector:
    matchLabels:
      {{- include "potj.componentSelector" (dict "ctx" .ctx "component" .component) | nindent 6 }}
{{- end }}
{{- define "potj.np.db" -}}
{{- if eq .Values.postgresql.mode "cnpg" }}
- to:
    - podSelector:
        matchLabels:
          cnpg.io/cluster: {{ include "potj.dbCluster" . }}
  ports:
    - port: 5432
      protocol: TCP
{{- else if .Values.networkPolicy.egress.database }}
- to:
    {{- toYaml .Values.networkPolicy.egress.database | nindent 4 }}
  ports:
    - port: {{ .Values.postgresql.external.port }}
      protocol: TCP
{{- else }}
- ports:
    - port: {{ .Values.postgresql.external.port }}
      protocol: TCP
{{- end }}
{{- end }}
{{- define "potj.np.outside" -}}
{{- with .Values.networkPolicy.egress.auth }}
{{ toYaml . }}
{{- end }}
{{- with .Values.networkPolicy.egress.internet }}
{{- if .enabled }}
- to:
    - ipBlock:
        cidr: {{ .cidr }}
        {{- with .except }}
        except:
          {{- toYaml . | nindent 10 }}
        {{- end }}
  ports:
    {{- range .ports }}
    - port: {{ . }}
      protocol: TCP
    {{- end }}
{{- end }}
{{- end }}
{{- end }}
