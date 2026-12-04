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
| `SCW_CONFIG_PATH` | A file that does not exist, so no `scw` CLI profile counts as a second source of credentials, region or zone ([setup runbook](../docs/runbooks/setup.md#3-organisation-api-key), step 3). Region and zone come only from the provider blocks. |
| `TF_VAR_state_passphrase` | State encryption; one passphrase per environment, kept in the password manager and the GitHub environment |
| `TF_VAR_llm_api_key` | `platform`: written to Secret Manager write-only, never stored in the state |

## Runbooks

[docs/runbooks](../docs/runbooks/README.md) has the procedures:
the [initial setup](../docs/runbooks/setup.md) (passphrases, bootstrap,
moving the DNS of both domains to Scaleway, the first apply of each stage,
the database spike, images, the Keycloak administrators) and
[upgrading the applications](../docs/runbooks/upgrade-apps.md).

## Applying an environment

```sh
export SCW_CONFIG_PATH="$HOME/.config/scw/none.yaml"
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
```

To tear it down, destroy the stages in reverse order, with two extra
steps:

```sh
export KUBECONFIG=~/.kube/potj-staging
tofu -chdir=infra/envs/staging/apps destroy
# The uploads claim is kept on uninstall (helm.sh/resource-policy: keep)
# and Loki's StatefulSet claim outlives its release; Kapsule does not
# delete volumes with the cluster. Deleting the claims deletes them.
kubectl -n potj delete pvc potj-media
tofu -chdir=infra/envs/staging/addons destroy
kubectl delete pvc --all -A
tofu -chdir=infra/envs/staging/platform destroy
```

Kapsule refuses to delete a cluster's last node pool ("a kapsule cluster
can't have less than 1 nodes"), so the platform destroy stops there.
Deleting the cluster removes that pool, so drop it from the state and
destroy again:

```sh
tofu -chdir=infra/envs/staging/platform state rm 'module.platform.module.kapsule.scaleway_k8s_pool.zone["nl-ams-3"]'
tofu -chdir=infra/envs/staging/platform destroy
rm ~/.kube/potj-staging
```

Use the pool the error names. Afterwards only the three secrets from
bootstrap stay in the project (`eso-credentials`, `registry-pull`,
`smtp-credentials`). Staging secrets are generated again on every create.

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

Settled on staging (2026-12-04):

- PostgreSQL: `potj_admin` may `CREATE EXTENSION vector`, `CREATE
  SCHEMA` and `ALTER DEFAULT PRIVILEGES`; the chart's `GRANT CONNECT` only
  warns. `db-init` and the migrations run.
- `sslmode=verify-full` against the private IP works for the app.
- File Storage works on `BASIC3-X` nodes with one `POP2` pool. It ignores
  `fsGroup` on ReadWriteMany volumes; the apps stage hands the uploads
  volume to UID 999 (`stacks/apps/media-permissions.sh`).
- Gateway API CRDs install without conflicting with Kapsule's Cilium.
- The ESO Scaleway provider (alpha) syncs all secrets.

Still open:

- Keycloak with `sslmode=require` until its JDBC URL gets the CA.
- Client IP behind the load balancer (PROXY protocol) for Keycloak's
  brute-force detection.
