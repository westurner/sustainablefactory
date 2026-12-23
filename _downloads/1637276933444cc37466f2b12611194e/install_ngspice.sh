#!/usr/bin/env bash
set -euo pipefail

# Install ngspice (Modified BSD core) for KiCad/kicad-happy SPICE verification.
# Idempotent: exits 0 if ngspice is already present on PATH.

if command -v ngspice >/dev/null 2>&1; then
  echo "ngspice already installed: $(ngspice --version 2>&1 | grep -m1 'ngspice-' || echo ok)"
  exit 0
fi

SUDO=""
if [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1; then
  SUDO="sudo"
fi

if command -v apt-get >/dev/null 2>&1; then
  export DEBIAN_FRONTEND=noninteractive
  $SUDO apt-get update
  $SUDO apt-get install -y --no-install-recommends ngspice
  $SUDO rm -rf /var/lib/apt/lists/*
elif command -v dnf >/dev/null 2>&1; then
  $SUDO dnf install -y ngspice
elif command -v brew >/dev/null 2>&1; then
  brew install ngspice
else
  echo "ERROR: No supported package manager (apt-get, dnf, brew) found to install ngspice." >&2
  exit 1
fi

echo "Installed ngspice: $(ngspice --version 2>&1 | grep -m1 'ngspice-' || echo ok)"
