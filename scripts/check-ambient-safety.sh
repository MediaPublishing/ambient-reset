#!/bin/zsh
set -euo pipefail

PROJECT_ROOT="${0:A:h:h}"

"$PROJECT_ROOT/scripts/check-screen-glow.sh"

if rg -n 'NSVisualEffectView|\.thinMaterial' "$PROJECT_ROOT/Sources/AmbientResetApp"; then
  echo "Ambient safety check failed: unsupported blur material found." >&2
  exit 1
fi

MATERIAL_MATCHES="$(rg -n '\.ultraThinMaterial' "$PROJECT_ROOT/Sources/AmbientResetApp" || true)"
MATERIAL_COUNT="$(printf '%s\n' "$MATERIAL_MATCHES" | sed '/^$/d' | wc -l | tr -d ' ')"
if [[ "$MATERIAL_COUNT" -gt 1 ]] || { [[ "$MATERIAL_COUNT" -eq 1 ]] && [[ "$MATERIAL_MATCHES" != *"AmbientStyle.swift"* ]]; }; then
  echo "Ambient safety check failed: luminous material must remain a single panel-level treatment." >&2
  exit 1
fi

echo "Ambient safety check: PASS"
