#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=14.0
mkdir -p build
flags=(-swift-version 6 -module-cache-path build/cache -import-objc-header Sources/Light.h)
swiftc "${flags[@]}" Sources/Mode.swift Tests/main.swift -o build/tests
build/tests
if [[ "${1:-}" == --test ]]; then exit 0; fi
if [[ "$(uname -m)" != arm64 ]]; then echo 'Apple Silicon required' >&2; exit 1; fi
bundle="build/外屏快捷键.app"
mkdir -p "$bundle/Contents/MacOS"
clang -Wall -Wextra -O2 -c Sources/Light.c -o build/Light.o
swiftc "${flags[@]}" -O Sources/*.swift build/Light.o -framework IOKit -framework Carbon -o "$bundle/Contents/MacOS/VXQuick"
cp Sources/Info.plist "$bundle/Contents/"
codesign --force --sign - "$bundle"
codesign --verify --deep --strict "$bundle"
echo "$bundle"
