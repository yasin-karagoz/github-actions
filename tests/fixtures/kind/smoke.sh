#!/usr/bin/env bash
# Smoke test run by the kind-e2e reusable workflow: deploy the fixture Helm
# chart into the Kind cluster and call it from inside the cluster.
set -euo pipefail

ns=smoke
kubectl create namespace "$ns" --dry-run=client -o yaml | kubectl apply -f -
helm upgrade --install smoke tests/fixtures/helm/hello --namespace "$ns" --wait --timeout 5m

kubectl -n "$ns" run probe --rm -i --restart=Never --image=curlimages/curl:8.24.0 \
  --overrides='{"spec":{"securityContext":{"runAsNonRoot":true,"runAsUser":100}}}' \
  -- curl -fsS --retry 5 --retry-all-errors http://smoke-hello/ | tee /tmp/probe.txt

grep -q '^Hostname: smoke-hello-' /tmp/probe.txt
echo "PASS: fixture chart answers inside the cluster"
