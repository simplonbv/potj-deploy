# infra: Prompts on the Job on Scaleway

OpenTofu for everything on Scaleway (`nl-ams`), including the Helm
releases. The design is in [../docs/scaleway.md](../docs/scaleway.md).

```text
bootstrap/          projects, state buckets, IAM applications (applied by a human)
modules/            network, kapsule, postgres, edge (LB IPs, DNS, TEM), secrets
stacks/             platform | addons | apps: one per stage, provider-agnostic
envs/<env>/<stage>/ backend, encryption, providers, tfvars; calls stacks/<stage>
```

Each stage has its own state, applied in this order:

| Stage | Creates | Needs |
| --- | --- | --- |
| `platform` | VPC, Kapsule, PostgreSQL, LB IPs, DNS, TEM, registry, Secret Manager secrets | `bootstrap` |
| `addons` | Gateway API CRDs, cert-manager + Let's Encrypt, Traefik, ESO, Keycloak operator, Loki + Fluent Bit, namespace `potj` | `platform` state |
| `apps` | ExternalSecrets, `potj-gateway`, `potj-idm`, `potj` releases, rollout check + `helm test` | `addons`, images in the registry |

Requirements: OpenTofu ≥ 1.11, `kubectl` and `helm` on the `PATH` (the
`apps` stage runs them after applying).

## Credentials

| Variable | Used by |
| --- | --- |
| `SCW_ACCESS_KEY`, `SCW_SECRET_KEY` | Scaleway provider and the S3 state backend (`AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` with the same values) |
| `TF_VAR_state_passphrase` | State encryption; one passphrase per environment, kept in the password manager and the GitHub environment |
| `TF_VAR_llm_api_key` | `platform`: written to Secret Manager write-only, never stored in the state |

## Bootstrap (once, with organisation credentials)

```sh
cd infra/bootstrap
export SCW_ACCESS_KEY=... SCW_SECRET_KEY=... SCW_DEFAULT_ORGANIZATION_ID=...
export TF_VAR_state_passphrase=...
tofu init && tofu apply
tofu output project_ids                  # into envs/<env>/platform/terraform.tfvars
tofu output -json ci_credentials         # into the GitHub environments
```

Then move the bootstrap state into the production bucket (add a `backend
"s3"` block like `envs/production/platform/backend.tf` with key
`bootstrap.tfstate`, and `tofu init -migrate-state`).

Before the first apply, check the permission set names in
`bootstrap/main.tf` with `scw iam permission-set list`.

## DNS

Each environment has its own domain, as a zone in its own project's
Scaleway DNS: `promptsonthejob.nl` in production, `promptsonthejob.dev` in
staging. Register each at Scaleway in that project, or point its name
servers at Scaleway DNS and create the zone there, before the first
`platform` apply. `.dev` is on the HSTS preload list, so staging only
works over HTTPS (it does anyway).

## Applying an environment

```sh
export SCW_ACCESS_KEY=... SCW_SECRET_KEY=...
export AWS_ACCESS_KEY_ID=$SCW_ACCESS_KEY AWS_SECRET_ACCESS_KEY=$SCW_SECRET_KEY
export TF_VAR_state_passphrase=... TF_VAR_llm_api_key=...
for stage in platform addons apps; do
  tofu -chdir=infra/envs/production/$stage init
  tofu -chdir=infra/envs/production/$stage apply
done
```

`apps` needs the images in the environment's registry
(`rg.nl-ams.scw.cloud/potj-<env>/{prompts-on-the-job-server,prompts-on-the-job-assets,gomcp}`)
with the tags in `envs/<env>/apps/terraform.tfvars`.

### Staging on demand

```sh
for stage in platform addons apps; do tofu -chdir=infra/envs/staging/$stage apply; done
scripts/e2e.sh   # against promptsonthejob.dev
for stage in apps addons platform; do tofu -chdir=infra/envs/staging/$stage destroy; done
```

Staging secrets are generated again on every create.

## Onboarding a municipality

1. Add the entry to `environments/<env>/municipalities.yaml`.
2. Add its `clientSecretRef.name` to `idp_secret_names` in
   `envs/<env>/platform/terraform.tfvars`; apply `platform`, then write the
   client secret into that Secret Manager secret (console or
   `scw secret version create`).
3. Apply `apps`: ESO syncs the secret, the app's setup Job creates the
   hub, the idm release's Job creates the organization and IdP.

## Recovering a stuck release

An interrupted apply can leave a release in `pending-upgrade`:

```sh
helm -n potj history potj
helm -n potj rollback potj <last deployed revision>
```

then apply `apps` again.

## Open items (phase 1 spikes)

- PostgreSQL: the chart's `db-init` runs `GRANT CONNECT`, which Scaleway
  does not allow on console-managed databases; CONNECT already comes from
  the `readwrite`/`readonly` privileges set here. Check whether `db-init`
  fails, and whether `potj_admin` may `CREATE EXTENSION vector`, `CREATE
  SCHEMA` and `ALTER DEFAULT PRIVILEGES`.
- `sslmode=verify-full` against the private IP (certificate names), and
  Keycloak with `sslmode=require` until its JDBC URL gets the CA.
- File Storage on `BASIC3-X` nodes without a POP2 pool.
- Gateway API CRDs: whether Kapsule's Cilium already installs them.
- The ESO Scaleway provider (alpha) with `name:` keys and JSON properties.
- Client IP behind the load balancer (PROXY protocol) for Keycloak's
  brute-force detection.
