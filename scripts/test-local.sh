#!/bin/bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
mkdir -p "$ROOT/build"
SOURCES=()
for source in "$ROOT"/BreezePic/*.swift; do
    if [[ "$(basename "$source")" != "BreezePicApp.swift" ]]; then
        SOURCES+=("$source")
    fi
done
xcrun swiftc -swift-version 6 -target "$(uname -m)-apple-macos14.0" \
    "${SOURCES[@]}" "$ROOT/Tests/BreezePicBehaviorTests.swift" -o "$ROOT/build/BreezePicBehaviorTests"
"$ROOT/build/BreezePicBehaviorTests"
