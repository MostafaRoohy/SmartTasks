#!/bin/sh
# Build and run the SmartTasks test suite.
#
# Requirements on Kubuntu / Ubuntu:
#   sudo apt install build-essential cmake qt6-base-dev qt6-declarative-dev
set -eu

cd "$(dirname "$0")"
REPO_ROOT=$(CDPATH= cd -- .. && pwd)

BUILD_DIR="${BUILD_DIR:-build}"
cmake -S . -B "$BUILD_DIR" -DCMAKE_BUILD_TYPE=Release
cmake --build "$BUILD_DIR" --parallel

export QT_QPA_PLATFORM="${QT_QPA_PLATFORM:-offscreen}"
export QT_QUICK_BACKEND="${QT_QUICK_BACKEND:-software}"

echo "== TaskTools wheel cycling unit tests =="
"$BUILD_DIR/tasktools_test" "$REPO_ROOT/tests/tst_tasktools.qml"

echo "== MouseHandler wheel event integration tests =="
"$BUILD_DIR/mousehandler_wheel_test" "$REPO_ROOT"

echo "All test suites passed."
