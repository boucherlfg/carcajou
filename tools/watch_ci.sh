#!/usr/bin/env bash
# Waits for the CI run of a commit (default: HEAD), prints its result and,
# on failure, the failed steps. Exit code 0 only if the run succeeded.
set -u
repo="boucherlfg/carcajou"
sha="$(git rev-parse "${1:-HEAD}")"

for _ in $(seq 1 180); do
  run="$(gh api "repos/$repo/actions/runs?head_sha=$sha" \
    --jq '.workflow_runs[0] // empty | "\(.id) \(.status) \(.conclusion) \(.html_url)"')"
  read -r id status conclusion url <<<"$run"
  if [ "${status:-}" = "completed" ]; then
    echo "CI $conclusion: $url"
    [ "$conclusion" = "success" ] && exit 0
    gh api "repos/$repo/actions/runs/$id/jobs" \
      --jq '.jobs[] | select(.conclusion != "success") | "job \(.id) \(.name): \(.conclusion)", (.steps[] | select(.conclusion == "failure") | "  failed step: \(.name)")'
    exit 1
  fi
  sleep 10
done
echo "Timed out waiting for CI on $sha"
exit 2
