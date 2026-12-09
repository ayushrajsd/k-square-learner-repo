#!/usr/bin/env bash
# Checks that everything Day 1 needs is installed and working.
# Usage (from the repo folder): bash scripts/check-setup.sh
ok=0

check () {
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then
    echo "  OK       $name"
  else
    echo "  MISSING  $name"
    ok=1
  fi
}

PY=python3
command -v python3 >/dev/null 2>&1 || PY=python

echo "Checking your setup..."
check "Docker is running"            docker info
check "kind is installed"            kind version
check "kubectl is installed"         kubectl version --client
check "Python 3.10 or newer"         $PY -c "import sys; assert sys.version_info >= (3, 10)"
check "Python package httpx"         $PY -c "import httpx"

echo
if [ $ok -eq 0 ]; then
  echo "All good. Post 'ready' in the cohort channel."
else
  echo "Something is missing. See SETUP.md, section 'If a check fails'."
fi
exit $ok
