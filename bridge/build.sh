#!/bin/sh
# Build the SmartTasks bridge QML plugin and copy it into the plasmoid package.
#
# Build requirements on Kubuntu / Ubuntu:
#   sudo apt install build-essential cmake qt6-base-dev qt6-declarative-dev
#
# The compiled library is bundled in package/contents/ui/bridge/ for end users,
# so this only needs to be run after changing smarttasksbridge.cpp or when
# packaging for another CPU architecture.
set -eu

cd "$(dirname "$0")"

BUILD_DIR="${BUILD_DIR:-build}"

cmake -S . -B "$BUILD_DIR" -DCMAKE_BUILD_TYPE=Release
cmake --build "$BUILD_DIR" --parallel

cp "$BUILD_DIR/libsmarttasksbridge.so" ../package/contents/ui/bridge/libsmarttasksbridge.so
echo "Built libsmarttasksbridge.so and copied it to package/contents/ui/bridge/."
