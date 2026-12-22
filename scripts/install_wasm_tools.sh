#!/usr/bin/env bash
set -euo pipefail

# Install wasm32-unknown-unknown, wasm-bindgen-cli (version-matched to Cargo.lock),
# and wasm-pack for browser JS glue generation of signals_simultr.wasm.
# Idempotent: exits quickly when matching versions are already installed.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
LOCKFILE="${REPO_ROOT}/src/signals-simultr/Cargo.lock"
INSTALL_BIN="${CARGO_HOME:-$HOME/.cargo}/bin"
mkdir -p "${INSTALL_BIN}"
export PATH="${INSTALL_BIN}:${PATH}"

# 1. Determine exact wasm-bindgen version from Cargo.lock (schema must match crate).
detect_wb_version() {
  if [ -n "${WASM_BINDGEN_VERSION:-}" ]; then
    echo "${WASM_BINDGEN_VERSION}"
    return
  fi
  if [ -f "${LOCKFILE}" ]; then
    local ver
    ver="$(awk '
      $0 == "name = \"wasm-bindgen\"" { found=1; next }
      found && $1 == "version" { gsub(/"/, "", $3); print $3; exit }
    ' "${LOCKFILE}")"
    if [ -n "${ver}" ]; then
      echo "${ver}"
      return
    fi
  fi
  echo "0.2.130"
}

WB_VERSION="$(detect_wb_version)"

# 2. Ensure wasm32-unknown-unknown rustup target is installed.
if command -v rustup >/dev/null 2>&1; then
  if rustup target list --installed | grep -qx "wasm32-unknown-unknown"; then
    echo "wasm32-unknown-unknown target already installed."
  else
    echo "Adding rustup target wasm32-unknown-unknown..."
    rustup target add wasm32-unknown-unknown
  fi
else
  echo "ERROR: rustup not found on PATH." >&2
  exit 1
fi

ARCH="$(uname -m)"
OS="$(uname -s)"
case "${OS}-${ARCH}" in
  Linux-x86_64)
    WB_TARGET="x86_64-unknown-linux-musl"
    WP_TARGET="x86_64-unknown-linux-musl"
    ;;
  Linux-aarch64)
    WB_TARGET="aarch64-unknown-linux-musl"
    WP_TARGET="aarch64-unknown-linux-musl"
    ;;
  Darwin-arm64)
    WB_TARGET="aarch64-apple-darwin"
    WP_TARGET="aarch64-apple-darwin"
    ;;
  Darwin-x86_64)
    WB_TARGET="x86_64-apple-darwin"
    WP_TARGET="x86_64-apple-darwin"
    ;;
  *)
    WB_TARGET=""
    WP_TARGET=""
    ;;
esac

if [ -d "${REPO_ROOT}/src/signals-simultr" ] && mkdir -p "${REPO_ROOT}/.tmp" 2>/dev/null && [ -w "${REPO_ROOT}/.tmp" ]; then
  TMP_BASE="${REPO_ROOT}/.tmp"
elif mkdir -p "${PWD}/.tmp" 2>/dev/null && [ -w "${PWD}/.tmp" ]; then
  TMP_BASE="${PWD}/.tmp"
else
  TMP_BASE="${HOME}/.cache/wasm-tools-tmp"
  mkdir -p "${TMP_BASE}"
fi
chmod 1777 "${TMP_BASE}" 2>/dev/null || true

# 3. Install wasm-bindgen-cli matching WB_VERSION.
CURRENT_WB=""
if command -v wasm-bindgen >/dev/null 2>&1; then
  CURRENT_WB="$(wasm-bindgen --version | awk '{print $2}' || true)"
fi

if [ "${CURRENT_WB}" = "${WB_VERSION}" ]; then
  echo "wasm-bindgen already installed: ${CURRENT_WB}"
else
  echo "Installing wasm-bindgen-cli ${WB_VERSION} (found: '${CURRENT_WB:-none}')..."
  INSTALLED_PREBUILT=0
  if [ -n "${WB_TARGET}" ] && command -v curl >/dev/null 2>&1; then
    WB_DIR="$(mktemp -d -p "${TMP_BASE}" wasm-bindgen.XXXXXX)"
    trap 'rm -rf "${WB_DIR}"' EXIT
    WB_URL="https://github.com/rustwasm/wasm-bindgen/releases/download/${WB_VERSION}/wasm-bindgen-${WB_VERSION}-${WB_TARGET}.tar.gz"
    if curl -fsSL "${WB_URL}" -o "${WB_DIR}/wb.tar.gz"; then
      tar -xzf "${WB_DIR}/wb.tar.gz" -C "${WB_DIR}"
      cp "${WB_DIR}/wasm-bindgen-${WB_VERSION}-${WB_TARGET}/wasm-bindgen" "${INSTALL_BIN}/"
      cp "${WB_DIR}/wasm-bindgen-${WB_VERSION}-${WB_TARGET}/wasm-bindgen-test-runner" "${INSTALL_BIN}/"
      chmod +x "${INSTALL_BIN}/wasm-bindgen" "${INSTALL_BIN}/wasm-bindgen-test-runner"
      INSTALLED_PREBUILT=1
    fi
    rm -rf "${WB_DIR}"
    trap - EXIT
  fi
  if [ "${INSTALLED_PREBUILT}" -eq 0 ]; then
    cargo install --locked wasm-bindgen-cli --version "${WB_VERSION}"
  fi
  echo "Installed wasm-bindgen: $(wasm-bindgen --version)"
fi

# 4. Install wasm-pack (prefer prebuilt release tarball; fall back to cargo install).
WASM_PACK_VERSION="${WASM_PACK_VERSION:-0.14.0}"
if command -v wasm-pack >/dev/null 2>&1; then
  echo "wasm-pack already installed: $(wasm-pack --version)"
else
  echo "Installing wasm-pack ${WASM_PACK_VERSION}..."
  INSTALLED_WP=0
  if [ -n "${WP_TARGET}" ] && command -v curl >/dev/null 2>&1; then
    WP_DIR="$(mktemp -d -p "${TMP_BASE}" wasm-pack.XXXXXX)"
    trap 'rm -rf "${WP_DIR}"' EXIT
    WP_URL="https://github.com/rustwasm/wasm-pack/releases/download/v${WASM_PACK_VERSION}/wasm-pack-v${WASM_PACK_VERSION}-${WP_TARGET}.tar.gz"
    if curl -fsSL "${WP_URL}" -o "${WP_DIR}/wp.tar.gz"; then
      tar -xzf "${WP_DIR}/wp.tar.gz" -C "${WP_DIR}"
      cp "${WP_DIR}/wasm-pack-v${WASM_PACK_VERSION}-${WP_TARGET}/wasm-pack" "${INSTALL_BIN}/"
      chmod +x "${INSTALL_BIN}/wasm-pack"
      INSTALLED_WP=1
    fi
    rm -rf "${WP_DIR}"
    trap - EXIT
  fi
  if [ "${INSTALLED_WP}" -eq 0 ]; then
    cargo install --locked wasm-pack --version "${WASM_PACK_VERSION}"
  fi
  echo "Installed wasm-pack: $(wasm-pack --version)"
fi
