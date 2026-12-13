#!/bin/zsh
set -euo pipefail

PROJECT_ROOT="${0:A:h:h}"
GLOW_CONTROLLER="$PROJECT_ROOT/Sources/AmbientResetApp/ScreenGlowController.swift"

if [[ ! -f "$GLOW_CONTROLLER" ]]; then
  echo "Screen glow check failed: controller is missing." >&2
  exit 1
fi

for REQUIRED in \
  'ignoresMouseEvents = true' \
  '.nonactivatingPanel' \
  '.canJoinAllSpaces' \
  '.fullScreenAuxiliary' \
  'accessibilityReduceMotion'; do
  if ! rg -q --fixed-strings "$REQUIRED" "$GLOW_CONTROLLER"; then
    echo "Screen glow check failed: missing safety contract '$REQUIRED'." >&2
    exit 1
  fi
done

FORBIDDEN='UNUserNotificationCenter|CGDisplayFade|CGWindowListCreateImage|AVCaptureDevice|screenCapture'
if rg -n "$FORBIDDEN" "$PROJECT_ROOT/Sources"; then
  echo "Screen glow check failed: notification, capture or display-fade API found." >&2
  exit 1
fi

echo "Screen glow safety check: PASS"
