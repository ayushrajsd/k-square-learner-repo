#!/usr/bin/env bash
# Runs once when a Codespace is created: installs kind and the Python packages.
set -euo pipefail

KIND_VERSION=v0.27.0
ARCH=$(uname -m)
case "$ARCH" in
  x86_64) KIND_ARCH=amd64 ;;
  aarch64|arm64) KIND_ARCH=arm64 ;;
  *) echo "Unsupported CPU type: $ARCH"; exit 1 ;;
esac
curl -fsSLo /tmp/kind "https://kind.sigs.k8s.io/dl/${KIND_VERSION}/kind-linux-${KIND_ARCH}"
sudo install -m 0755 /tmp/kind /usr/local/bin/kind

pip install --upgrade pip >/dev/null
pip install -r claims-app/requirements-dev.txt

echo
echo "Setup finished. Run: bash scripts/check-setup.sh"
