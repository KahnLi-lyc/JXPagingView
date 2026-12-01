#!/bin/bash
set -euo pipefail
SIMULATOR_ID="${1:?Usage: scripts/verify-release.sh <simulator-uuid> <fresh-output-directory>}"
OUTPUT="${2:?Supply a fresh output directory}"
if [[ -e "$OUTPUT" ]]; then
  echo "Refusing to overwrite release evidence: $OUTPUT" >&2
  exit 2
fi
mkdir -p "$OUTPUT"
OUTPUT="$(cd "$OUTPUT" && pwd)"
cd "$(dirname "$0")/.."

xcodebuild -version | tee "$OUTPUT/xcode-version.log"
xcrun swift --version | tee "$OUTPUT/swift-version.log"
xcrun simctl list runtimes -j > "$OUTPUT/runtimes.json"
xcrun simctl list devices -j > "$OUTPUT/devices.json"
BUILD_ROOT="${CODEX_CACHE_DIR:-$OUTPUT/Build}"
PACKAGE_FLAGS=(-clonedSourcePackagesDirPath "${CODEX_DEPENDENCIES_DIR:-$BUILD_ROOT/SourcePackages}")
BUILD_SETTINGS=(SWIFT_STRICT_CONCURRENCY=complete SWIFT_SUPPRESS_WARNINGS=NO
  "SWIFT_TREAT_WARNINGS_AS_ERRORS=${JX_WARNINGS_AS_ERRORS:-YES}")
DEMO_SETTINGS=("${BUILD_SETTINGS[@]}")
if [[ "${JX_TEST_LEGACY_FALLBACK:-false}" == true ]]; then
  # 旧系统只需要运行 Demo 的回退集成测试，交互用例需要 iOS 26。
  DEMO_SETTINGS+=(-only-testing:JXPagingViewDemoTests)
fi

status=0
scripts/test-ios.sh "$SIMULATOR_ID" "$BUILD_ROOT/Library" -- \
  "${PACKAGE_FLAGS[@]}" "${BUILD_SETTINGS[@]}" -resultBundlePath "$OUTPUT/Library.xcresult" \
  2>&1 | tee "$OUTPUT/library.log" || status=1
scripts/test-demo.sh "$SIMULATOR_ID" "$OUTPUT/Demo" \
  "${PACKAGE_FLAGS[@]}" "${DEMO_SETTINGS[@]}" || status=1
scripts/check-consumer.sh "$OUTPUT/Consumers" -- \
  "${PACKAGE_FLAGS[@]}" "${BUILD_SETTINGS[@]}" \
  2>&1 | tee "$OUTPUT/consumers.log" || status=1

shopt -s nullglob
logs=("$OUTPUT/"*.log "$OUTPUT/Demo/"*.log "$OUTPUT/Consumers/"*.log)
scripts/check-concurrency-diagnostics.sh "${logs[@]}" || status=1
exit "$status"
