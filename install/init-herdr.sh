#!/usr/bin/env bash
# Initialize (or reuse) this desk's Herdr Space.
#
# The layout and the agent panes are owned by DeskOps: `deskops runtime init`
# reads desk/config.json and the desk documents, starts the Herdr server when
# needed, and refuses to duplicate an existing Space. This script only pins the
# repository root and the Herdr executable.
set -euo pipefail

SETUP_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
DESKOPS_BIN="${DESKOPS_BIN:-deskops}"
HERDR_BIN="${HERDR_BIN:-herdr}"

if ! command -v "$DESKOPS_BIN" >/dev/null 2>&1; then
  printf 'deskops not found on PATH (looked for %s).\n' "$DESKOPS_BIN" >&2
  printf 'Install the DeskOps tool first, or set DESKOPS_BIN.\n' >&2
  exit 1
fi

if ! command -v "$HERDR_BIN" >/dev/null 2>&1; then
  printf 'Herdr not found on PATH (looked for %s).\n' "$HERDR_BIN" >&2
  printf 'Install it first: https://herdr.dev/docs/install/\n' >&2
  exit 1
fi

exec "$DESKOPS_BIN" runtime init --root "$SETUP_ROOT" --herdr "$HERDR_BIN" "$@"
