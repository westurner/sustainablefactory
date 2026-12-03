#!/usr/bin/env bash
set -euo pipefail

MODE="${1:---all}"

if [[ -d "$HOME/.cargo/bin" ]]; then
  export PATH="$HOME/.cargo/bin:$PATH"
fi

case "$MODE" in
  --all)
    exec make tautochrone_all
    ;;
  --fast)
    exec make tautochrone_fast
    ;;
  --bio)
    exec make bio_qci_all
    ;;
  *)
    echo "Usage: $0 [--all|--fast|--bio]" >&2
    exit 2
    ;;
esac
