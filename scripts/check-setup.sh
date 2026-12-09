#!/usr/bin/env bash
# Checks that your Google Cloud workspace is ready.
# Run in Cloud Shell, from the fde folder: bash scripts/check-setup.sh
ok=0
ZONE=asia-south1-a
REGION=asia-south1

check () {
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then
    echo "  OK       $name"
  else
    echo "  MISSING  $name"
    ok=1
  fi
}

PROJECT=$(gcloud config get-value project 2>/dev/null)

echo "Checking your setup..."
check "A project is selected (${PROJECT:-none})"  test -n "$PROJECT"
check "Docker works"                               docker info
check "Cluster fde exists"                         gcloud container clusters describe fde --zone "$ZONE"
check "kubectl can reach the cluster"              kubectl get nodes
check "Image registry claimdesk exists"            gcloud artifacts repositories describe claimdesk --location "$REGION"
check "Cloud Build is switched on"                 sh -c "gcloud services list --enabled --format='value(config.name)' | grep -q cloudbuild.googleapis.com"
check "Python package httpx"                       python3 -c "import httpx"

echo
if [ $ok -eq 0 ]; then
  echo "All good. Post 'ready' in the cohort channel."
else
  echo "Something is missing. See SETUP.md, section 'If a check fails'."
fi
exit $ok
