#!/usr/bin/env bash
# Checks the built web app against the bundle budget.
#
# The CanvasKit engine (build/web/canvaskit, ~38 MB) is excluded: it is served
# from the Flutter CDN by default and cached by the browser separately from the
# app bundle. What is measured here is what our code and assets contribute.
#
# Usage: scripts/web_budget.sh [build-dir]   (default build/web)
set -euo pipefail

BUILD_DIR="${1:-build/web}"

if [ ! -f "$BUILD_DIR/main.dart.js" ]; then
  echo "error: $BUILD_DIR/main.dart.js not found - run 'flutter build web' first" >&2
  exit 1
fi

js_raw=$(wc -c < "$BUILD_DIR/main.dart.js")
js_gzip=$(gzip -9 -c "$BUILD_DIR/main.dart.js" | wc -c)
fonts_raw=$(find "$BUILD_DIR/assets/assets/fonts" -name '*.ttf' -print0 2>/dev/null \
  | xargs -0 cat 2>/dev/null | wc -c || echo 0)
assets_raw=$(du -sb "$BUILD_DIR/assets" | cut -f1)

# Budgets are ~12% above the measured baseline, so real regressions fail while
# routine dependency bumps still fit. Update them deliberately, with a note in
# docs/PERFORMANCE.md.
declare -a NAMES=( "main.dart.js (raw)" "main.dart.js (gzip)" "bundled fonts" "assets total" )
declare -a VALUES=( "$js_raw" "$js_gzip" "$fonts_raw" "$assets_raw" )
declare -a BUDGETS=( 4400000 1300000 2200000 3800000 )

failed=0
printf '%-22s %12s %12s %8s\n' "metric" "measured" "budget" "status"
for i in "${!NAMES[@]}"; do
  value=${VALUES[$i]}
  budget=${BUDGETS[$i]}
  if [ "$value" -gt "$budget" ]; then
    status="FAIL"
    failed=1
  else
    status="ok"
  fi
  printf '%-22s %12d %12d %8s\n' "${NAMES[$i]}" "$value" "$budget" "$status"
done

if [ "$failed" -ne 0 ]; then
  echo "error: web bundle exceeds its budget" >&2
  exit 1
fi
echo "web bundle is within budget"
