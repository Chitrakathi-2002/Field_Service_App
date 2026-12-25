#!/usr/bin/env bash
# Build the web app or the APK for staging or production. Used by .github/workflows/build.yml.
#   build.sh web|apk
# Settings (environment variables, all public): APP_ENV, API_BASE_URL, MAP_TILE_URL, VERSION
set -euo pipefail
target="${1:?web or apk}"
cd "$(dirname "$0")/../.."

fail() { echo "::error::$1"; exit 1; }
[[ "${APP_ENV:-}" =~ ^(staging|production)$ ]] || fail "APP_ENV must be staging or production"
# Without an address the app would quietly use a developer's PC (see app_config.dart).
[[ "${API_BASE_URL:-}" =~ ^https://[^/]+/api/v1$ ]] || fail "API_BASE_URL must look like https://api.example.com/api/v1, but is '${API_BASE_URL:-}'"

version="${VERSION:-}"
[ -n "$version" ] || version="$(sed -nE 's/^version: *([0-9.]+).*/\1/p' pubspec.yaml)"
# The number of commits: it grows with every merge, as Android demands for an update, and the
# same commit always gets the same number.
number="$(git rev-list --count HEAD)"
echo "Building $target $version ($number) for $APP_ENV, API $API_BASE_URL"

arguments=(
  --release --no-pub --build-name="$version" --build-number="$number"
  --dart-define=APP_ENV="$APP_ENV"
  --dart-define=API_BASE_URL="$API_BASE_URL"
)
if [ -n "${MAP_TILE_URL:-}" ]; then
  arguments+=(--dart-define=MAP_TILE_URL="$MAP_TILE_URL")
elif [ "$APP_ENV" = production ]; then
  echo "::warning::MAP_TILE_URL is empty: production would use the public OpenStreetMap server, which app_config.dart allows for development only."
fi
flutter build "$target" "${arguments[@]}"
