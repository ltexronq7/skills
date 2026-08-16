#!/usr/bin/env bash
#
# Set up the google-plugins marketplace and install its plugins.
#
# Tested on ChromeOS (Crostini / "Linux development environment"), but nothing
# here is Chromebook-specific -- it works on any Linux or macOS box with the
# Claude Code CLI available.
#
# Usage:
#   ./setup-google-plugins.sh                 # marketplace + every plugin
#   ./setup-google-plugins.sh bigquery looker # marketplace + just those
#   ./setup-google-plugins.sh --list          # show what's available, install nothing
#
set -euo pipefail

MARKETPLACE_REPO="google/skills"
MARKETPLACE_NAME="google-plugins"

ALL_PLUGINS=(
  alloydb
  alloydb-omni
  bigquery
  bigtable
  cloud-sql-mysql
  cloud-sql-postgresql
  cloud-sql-sqlserver
  data-agent-kit-starter-pack
  dataproc
  db-context-engineering
  firestore-native
  google-cloud-storage
  knowledge-catalog
  looker
  oracledb
  spanner
)

if [[ "${1:-}" == "--list" ]]; then
  printf '%s\n' "${ALL_PLUGINS[@]}"
  exit 0
fi

if ! command -v claude >/dev/null 2>&1; then
  cat >&2 <<'EOF'
error: the `claude` CLI is not on your PATH.

On a Chromebook, first turn on the Linux development environment
(Settings -> Advanced -> Developers -> Linux), open the Terminal app, then:

    curl -fsSL https://claude.ai/install.sh | bash

Re-open the terminal so PATH picks it up, then run this script again.
EOF
  exit 1
fi

echo "==> Adding marketplace ${MARKETPLACE_REPO}"
# Adding an already-added marketplace is not an error worth aborting on.
claude plugin marketplace add "${MARKETPLACE_REPO}" || \
  echo "    (already present -- continuing)"

if [[ $# -gt 0 ]]; then
  plugins=("$@")
else
  plugins=("${ALL_PLUGINS[@]}")
fi

failed=()
for p in "${plugins[@]}"; do
  echo "==> Installing ${p}"
  if ! claude plugin install "${p}@${MARKETPLACE_NAME}" -y; then
    failed+=("${p}")
  fi
done

echo
echo "==> Installed plugins"
claude plugin list

if [[ ${#failed[@]} -gt 0 ]]; then
  echo
  echo "The following plugins failed to install: ${failed[*]}" >&2
  exit 1
fi

cat <<'EOF'

Done. Most of these plugins talk to a Google Cloud service and need
credentials before their skills do anything useful:

    gcloud auth application-default login

Per-plugin settings (project, region, instance, and so on) are set with
either of:

    claude plugin install <plugin>@google-plugins --config KEY=VALUE
    /plugin configure <plugin>@google-plugins     # inside Claude Code

Run `claude plugin details <plugin>@google-plugins` to see what a plugin
ships and what it costs in tokens.
EOF
