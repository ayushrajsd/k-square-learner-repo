#!/usr/bin/env bash
# Installs everything the program needs on your Ubuntu VM, in one go.
# Run it on the VM, from the course folder:  bash scripts/setup-vm.sh
# Safe to run again: it skips what is already installed.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
# No questions during installs, and wait (up to 10 minutes) if Ubuntu's own
# automatic updates are still running on a freshly started VM.
APT="sudo DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=a apt-get -o DPkg::Lock::Timeout=600"
VENV="$HOME/fde-venv"

step () { echo; echo "=== $1"; }

step "1/5  Basic tools (git, curl, Python, nano)"
$APT update -y
$APT install -y apt-transport-https ca-certificates gnupg curl git \
  python3 python3-venv python3-pip nano

step "2/5  Google Cloud CLI, kubectl and the GKE sign-in plugin"
# Ubuntu images on Google Cloud ship an older gcloud as a snap. We remove it so
# there is only one gcloud on the machine: the one installed below.
for s in google-cloud-cli google-cloud-sdk; do
  if snap list "$s" >/dev/null 2>&1; then sudo snap remove "$s" || true; fi
done
curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg \
  | sudo gpg --dearmor --yes -o /usr/share/keyrings/cloud.google.gpg
echo "deb [signed-by=/usr/share/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" \
  | sudo tee /etc/apt/sources.list.d/google-cloud-sdk.list >/dev/null
$APT update -y
$APT install -y google-cloud-cli kubectl google-cloud-cli-gke-gcloud-auth-plugin

step "3/5  Docker"
$APT install -y docker.io docker-buildx
sudo systemctl enable --now docker
# Lets you run docker without sudo. It takes effect after you reconnect.
sudo usermod -aG docker "$USER"

step "4/5  Python space for the helper scripts ($VENV)"
if [ ! -d "$VENV" ]; then
  python3 -m venv "$VENV"
fi
"$VENV/bin/pip" install --quiet --upgrade pip
"$VENV/bin/pip" install --quiet -r "$REPO_DIR/claims-app/requirements-dev.txt"

step "5/5  Open the Python space automatically in every new terminal"
if ! grep -q "fde-venv/bin/activate" "$HOME/.bashrc"; then
  echo 'source ~/fde-venv/bin/activate' >> "$HOME/.bashrc"
fi

echo
echo "Installed:"
gcloud --version | head -1
kubectl version --client 2>/dev/null | head -1
gke-gcloud-auth-plugin --version 2>/dev/null | head -1 || true
docker --version
"$VENV/bin/python" --version
echo
echo "Done. Next: close this SSH window and open a new one (so Docker works"
echo "without sudo), then continue with the next step of the setup guide."
