#!/usr/bin/env bash
# Apply one OpenTofu stage of staging, non-interactively (used by
# .github/workflows/staging.yaml; works from a workstation too, with the
# credentials of docs/runbooks/setup.md step 8 and env=staging).
#
# Usage: scripts/staging-apply.sh platform|addons|apps
#   Writes the stage's result to $GITHUB_STEP_SUMMARY when set.
set -euo pipefail

stage="${1:?usage: $0 platform|addons|apps}"
case "${stage}" in
  platform | addons | apps) ;;
  *) echo "unknown stage: ${stage}" >&2; exit 2 ;;
esac

root="$(cd "$(dirname "$0")/.." && pwd)"
dir="${root}/infra/envs/staging/${stage}"
log="$(mktemp)"
trap 'rm -f "${log}"' EXIT

tofu -chdir="${dir}" init -input=false -no-color >/dev/null
status=0
tofu -chdir="${dir}" apply -auto-approve -input=false -no-color -lock-timeout=10m 2>&1 \
  | tee "${log}" || status=$?

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  {
    echo "### ${stage}"
    echo
    echo '```text'
    grep -E '^(Plan:|No changes\.|Apply complete!|Error:)' "${log}" || echo "(no summary line)"
    echo '```'
  } >> "${GITHUB_STEP_SUMMARY}"
fi
exit "${status}"
