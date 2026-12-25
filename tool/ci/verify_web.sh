#!/usr/bin/env bash
# Check a published web app from outside. Changes nothing.
#   verify_web.sh https://app.example.com <folder of the build that was published>
set -euo pipefail
url="${1:?address}"
build="${2:?folder}"
page="$(mktemp)"
trap 'rm -f "$page"' EXIT
failed=0
result() { if [ "$1" = 0 ]; then echo "ok    $2"; else echo "FAIL  $2"; failed=1; fi; }
get() { curl -fsS --max-time 20 --retry 3 --retry-delay 3 "$1" -o "$page"; }

# version.json is written by flutter build. The new one can need a moment to reach every server.
expected="$(jq -cS . "$build/version.json")"
status=1
for _ in $(seq 12); do
  if get "$url/version.json?at=$(date +%s)" && [ "$(jq -cS . "$page")" = "$expected" ]; then
    status=0
    break
  fi
  sleep 5
done
result "$status" "the new version is online: $(jq -r '"\(.version) (\(.build_number))"' <<< "$expected")"

status=0
get "$url/" && grep -q 'flutter_bootstrap.js' "$page" || status=1
result "$status" "the start page loads"

status=0
get "$url/main.dart.js" && cmp -s "$page" "$build/main.dart.js" || status=1
result "$status" "the program is the one that was built"

status=0
get "$url/any/deep/link" && grep -q 'flutter_bootstrap.js' "$page" || status=1
result "$status" "a link into the app opens the app"

status=0
curl -fsSI --max-time 20 "$url/" | tr -d '\r' | grep -qiE '^cache-control:.*(no-cache|max-age=0)' || status=1
result "$status" "browsers ask for a new version at every start"
exit "$failed"
