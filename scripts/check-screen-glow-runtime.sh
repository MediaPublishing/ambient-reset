#!/bin/zsh
set -euo pipefail

PROJECT_ROOT="${0:A:h:h}"
APP_BUNDLE="$("$PROJECT_ROOT/scripts/build-app.sh")"
EXECUTABLE="$APP_BUNDLE/Contents/MacOS/AmbientReset"

"$EXECUTABLE" --self-check-glow
