#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="AppReclaim"
SOURCE_APP="$ROOT_DIR/dist/$APP_NAME.app"
TARGET_APP="/Applications/$APP_NAME.app"

if [[ ! -d "$SOURCE_APP" ]]; then
  echo "Build the app first with ./script/build_and_run.sh or ./script/build_and_run.sh --verify" >&2
  exit 1
fi

rm -rf "$TARGET_APP"
cp -R "$SOURCE_APP" "$TARGET_APP"

echo "Installed $APP_NAME to $TARGET_APP"
