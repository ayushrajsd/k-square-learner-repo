#!/usr/bin/env bash
# Checks that your Google Cloud workspace is ready.
# Run it on your VM, from the course folder: bash scripts/check-setup.sh
ok=0
# The zone of your cluster fde (asia-south1-a unless you had to use another one).
ZONE=$(gcloud container clusters list --filter=name=fde --format='value(location)' 2>/dev/null | head -1)
ZONE=${ZONE:-asia-south1-a}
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
ACCOUNT=$(gcloud config get-value account 2>/dev/null)

check "Signed in to gcloud as you (${ACCOUNT:-nobody})" sh -c 'test -n "$1" && ! printf %s "$1" | grep -q gserviceaccount.com' _ "$ACCOUNT"
check "A project is selected (${PROJECT:-none})"  test -n "$PROJECT"
check "kubectl is installed"                       kubectl version --client
check "GKE sign-in plugin is installed"            gke-gcloud-auth-plugin --version
check "Docker works without sudo"                  docker info
check "Docker can sign in to the registry"         grep -q "asia-south1-docker.pkg.dev" "$HOME/.docker/config.json"
check "Cluster fde exists"                         gcloud container clusters describe fde --zone "$ZONE"
check "kubectl can reach the cluster (Ready nodes)" sh -c "kubectl get nodes --no-headers | grep -qw Ready"
check "Image registry claimdesk exists"            gcloud artifacts repositories describe claimdesk --location "$REGION"
check "Python package httpx"                       python3 -c "import httpx"

echo
if [ $ok -eq 0 ]; then
  echo "All good. Your setup is ready."
else
  echo "Something is missing. See SETUP.md, section 'If a check fails'."
fi
exit $ok
