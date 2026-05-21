#!/bin/bash
# repro.sh - Validate io-fontdue implementation
# RED phase: Tests should exit with 1 if any failures
# GREEN phase: All tests pass, exit code 0 indicates success

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PASSED=0
FAILED=0

echo "=== io-fontdue Reproduction Validation ==="
echo ""

run_test() {
    local test_name="$1"
    echo "--- $test_name ---"
    if io "$SCRIPT_DIR/tests/$test_name" 2>&1; then
        PASSED=$((PASSED + 1))
        echo "  SUITE: $test_name PASSED"
    else
        FAILED=$((FAILED + 1))
        echo "  SUITE: $test_name FAILED"
    fi
    echo ""
}

# Run all test suites
run_test "test_Math.io"
run_test "test_Metrics.io"
run_test "test_Geometry.io"
run_test "test_Raster.io"
run_test "test_Font.io"
run_test "test_Layout.io"

echo "=========================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "=========================================="

if [ "$FAILED" -gt 0 ]; then
    echo "REPRO FAILED"
    exit 1
else
    echo "REPRO SUCCESS"
    exit 0
fi
