#!/usr/bin/env bash
# Builds the management portal for a static host. Used by Frontend/management_web/vercel.json.
# API_BASE_URL must be set, e.g. https://class-master-api.onrender.com/api
set -euo pipefail

: "${API_BASE_URL:?Set API_BASE_URL to the API address, ending in /api}"
FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.1}"

if ! command -v flutter >/dev/null; then
    [ -d "$HOME/flutter" ] || git clone --quiet --depth 1 --branch "$FLUTTER_VERSION" https://github.com/flutter/flutter.git "$HOME/flutter"
    export PATH="$HOME/flutter/bin:$PATH"
fi

cd "$(dirname "$0")/../Frontend/management_web"
# The app reads this file at start-up. It is public, so it only ever holds the API address.
echo "API_BASE_URL=$API_BASE_URL" > .env
flutter pub get
# --no-web-resources-cdn: the portal brings its own engine files, so it also starts on slow or filtered internet.
flutter build web --release --no-web-resources-cdn
