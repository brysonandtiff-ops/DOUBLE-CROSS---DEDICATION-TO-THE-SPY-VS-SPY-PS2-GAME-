#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="${ROOT_DIR}/godot"

GODOT_BIN=""
if command -v godot4 >/dev/null 2>&1; then
  GODOT_BIN="$(command -v godot4)"
elif command -v godot >/dev/null 2>&1; then
  GODOT_BIN="$(command -v godot)"
elif [[ -x "/tmp/godot4/Godot_v4.3-stable_linux.x86_64" ]]; then
  GODOT_BIN="/tmp/godot4/Godot_v4.3-stable_linux.x86_64"
else
  echo "ERROR: Godot 4.3 executable not found in PATH (tried godot4, godot, /tmp/godot4/Godot_v4.3-stable_linux.x86_64)." >&2
  exit 1
fi

echo "Launching DOUBLE CROSS V16 — 2-Player Story Playtest Edition..."
exec "${GODOT_BIN}" --path "${PROJECT_DIR}" "$@"
