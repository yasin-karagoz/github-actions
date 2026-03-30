#!/bin/bash
set -e

RUNNER_NAME="${RUNNER_NAME:-local-runner-$(hostname)}"
RUNNER_WORK_DIR="${RUNNER_WORK_DIR:-_work}"
RUNNER_LABELS="${RUNNER_LABELS:-local,docker,mac}"

if [ -z "${GITHUB_URL}" ]; then
  echo "ERROR: GITHUB_URL is required (e.g. https://github.com/owner/repo or https://github.com/owner)"
  exit 1
fi

if [ -z "${RUNNER_TOKEN}" ]; then
  echo "ERROR: RUNNER_TOKEN is required. Generate one at:"
  echo "  Repo: Settings > Actions > Runners > New self-hosted runner"
  echo "  Org:  Settings > Actions > Runners > New runner"
  exit 1
fi

./config.sh \
  --url "${GITHUB_URL}" \
  --token "${RUNNER_TOKEN}" \
  --name "${RUNNER_NAME}" \
  --work "${RUNNER_WORK_DIR}" \
  --labels "${RUNNER_LABELS}" \
  --unattended \
  --replace

cleanup() {
  echo "Deregistering runner..."
  ./config.sh remove --unattended --token "${RUNNER_TOKEN}" || true
}
trap cleanup SIGTERM SIGINT

./run.sh &
wait $!
