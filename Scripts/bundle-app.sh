#!/bin/sh
set -eu

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
ROOT_DIR=$(cd "$SCRIPT_DIR/.." && pwd)

if [ "$#" -eq 0 ]; then
    swift build
    APP_BINARY="$(swift build --show-bin-path)/DefaultBrowserSelect"
    APP_BUNDLE="$ROOT_DIR/.build/DefaultBrowserSelect.app"
elif [ "$#" -eq 2 ]; then
    APP_BINARY=$1
    APP_BUNDLE=$2
else
    printf 'Usage: %s [app-binary app-bundle-path]\n' "$0" >&2
    exit 64
fi

if [ ! -x "$APP_BINARY" ]; then
    printf 'App executable is missing or not executable: %s\n' "$APP_BINARY" >&2
    exit 1
fi

CONTENTS_DIR="$APP_BUNDLE/Contents"
mkdir -p "$CONTENTS_DIR/MacOS"
cp "$APP_BINARY" "$CONTENTS_DIR/MacOS/DefaultBrowserSelect"
cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

printf 'Created %s\n' "$APP_BUNDLE"
