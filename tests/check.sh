#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

PRETTY=cat
if command -v xcbeautify >/dev/null 2>&1; then
  PRETTY="xcbeautify"
fi

LOG=$(mktemp)
DERIVED_DATA=$(mktemp -d "${TMPDIR:-/tmp}/claudebar-derived-data.XXXXXX")
trap "rm -f $LOG; rm -rf $DERIVED_DATA" EXIT

echo "==> XcodeGen"
xcodegen generate --spec project.yml

echo "==> SwiftLint"
swiftlint lint --strict --quiet --no-cache

echo "==> Debug build"
set -o pipefail
xcodebuild \
  -project ClaudeBar.xcodeproj \
  -scheme ClaudeBar \
  -configuration Debug \
  -destination 'generic/platform=macOS' \
  -derivedDataPath "$DERIVED_DATA" \
  CODE_SIGNING_ALLOWED=NO \
  build \
  2>&1 | tee "$LOG" | $PRETTY

WARN=$(grep ": warning:" "$LOG" | grep -v "$DERIVED_DATA" || true)
if [[ -n "$WARN" ]]; then
  echo ""
  echo "==> Warnings in project source (failing):"
  echo "$WARN"
  exit 1
fi

echo "==> OK"
