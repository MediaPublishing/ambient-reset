#!/bin/zsh
set -euo pipefail

PROJECT_ROOT="${0:A:h:h}"
APP_BUNDLE="$("$PROJECT_ROOT/scripts/build-app.sh")"
EXECUTABLE="$APP_BUNDLE/Contents/MacOS/AmbientReset"

"$EXECUTABLE" --reset-onboarding --demo-now --smoke-exit=8 &
APP_PID=$!
sleep 2

if ! kill -0 "$APP_PID" 2>/dev/null; then
  echo "Runtime smoke failed: Ambient Reset process did not start." >&2
  wait "$APP_PID" || true
  exit 1
fi

for _ in {1..10}; do
  if ! kill -0 "$APP_PID" 2>/dev/null; then
    if wait "$APP_PID"; then
      echo "Runtime smoke: PASS"
      exit 0
    fi
    echo "Runtime smoke failed: Ambient Reset exited with an error." >&2
    exit 1
  fi
  sleep 1
done

kill "$APP_PID" 2>/dev/null || true
wait "$APP_PID" 2>/dev/null || true
echo "Runtime smoke failed: Ambient Reset did not honor --smoke-exit." >&2
exit 1
