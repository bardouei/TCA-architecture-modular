#!/usr/bin/env bash
# Run only after build-for-testing, on a dedicated GitHub Actions runner.
set -euo pipefail

results="${RUNNER_TEMP:?Set RUNNER_TEMP to a temporary directory}/simulator-results"
mkdir -p "$results"
device="${TEST_DEVICE_ID:?Set TEST_DEVICE_ID to the CI simulator UDID}"

run_suite() {
  local name="$1" filter="$2"
  xcrun simctl bootstatus "$device" -b > "$results/$name.boot.log" || return $?
  xcodebuild test-without-building \
    -skipMacroValidation -disableAutomaticPackageResolution \
    -project TCAtest.xcodeproj -scheme TCAtest \
    -destination "platform=iOS Simulator,id=$device" \
    -parallel-testing-enabled NO -only-testing:"$filter" \
    -resultBundlePath "$results/$name.xcresult" \
    CODE_SIGNING_ALLOWED=NO 2>&1 | tee "$results/$name.log" || return $?
  xcrun xcresulttool get test-results summary --path "$results/$name.xcresult" \
    > "$results/$name.json" || return $?
  python3 - "$results/$name.json" <<'PYTHON'
import json, sys
with open(sys.argv[1]) as summary:
    counts = json.load(summary)
if counts["passedTests"] < 2 or counts["failedTests"] or counts["skippedTests"]:
    sys.exit("Expected both selected tests to pass without skips: " + sys.argv[1])
PYTHON
}

run_suite unit TCAtestTests
if run_suite ui TCAtestUITests/TCAtestUITests; then
  exit 0
else
  status=$?
fi

# Recover only the known XCTest bootstrap crash, never an executed test failure.
if [[ "$status" != 65 ]] ||
   ! grep -Fq 'TCAtestUITests-Runner' "$results/ui.log" ||
   ! grep -Fq 'The test runner crashed while preparing to run tests' "$results/ui.log" ||
   ! grep -Fq 'handleStalledWait' "$results/ui.log" ||
   grep -Eq 'Test [Cc]ase .* (started|passed|failed)|Executed [1-9][0-9]* tests?' "$results/ui.log"; then
  exit "$status"
fi

echo '::warning::XCTest stalled before the first UI test. Restarting on a clean CI simulator once.'
echo "UI_BOOTSTRAP_RETRIED=true" >> "$GITHUB_ENV"
xcrun simctl shutdown "$device"
# Erase only the disposable device created by this workflow.
xcrun simctl list devices available | grep -F "CI-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT ($device)" > /dev/null
xcrun simctl erase "$device"
run_suite ui-retry TCAtestUITests/TCAtestUITests
