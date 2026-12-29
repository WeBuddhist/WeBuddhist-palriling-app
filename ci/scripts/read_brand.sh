#!/usr/bin/env bash
# ---------------------------------------------------------------------------
# Usage: ci/scripts/read_brand.sh <app-id>
#
# Checks brand/<app-id>/brand.json and prints what a release build needs from
# it, as KEY=value lines for $GITHUB_ENV or $GITHUB_OUTPUT. The package name
# comes from the brand file only, so a community app can never be built or
# uploaded as WeBuddhist (org.pecha.app).
# ---------------------------------------------------------------------------
set -euo pipefail

fail() { echo "::error::$*" >&2; exit 1; }

brand="${1:-}"
[[ "$brand" =~ ^[a-z0-9-]+$ ]] || fail "Usage: read_brand.sh <app-id> (got '${brand}')"

file="brand/${brand}/brand.json"
[[ -f "$file" ]] || fail "$file does not exist."

id="$(jq -r '.BRAND_ID // ""' "$file")"
name="$(jq -r '.BRAND_APP_NAME // ""' "$file")"
package="$(jq -r '.BRAND_PACKAGE_NAME // ""' "$file")"

[[ "$id" == "$brand" ]] || fail "$file has BRAND_ID '${id}', expected '${brand}'."
[[ -n "$name" && "$name" != *$'\n'* ]] || fail "$file needs a one-line BRAND_APP_NAME."
[[ "$package" =~ ^[A-Za-z][A-Za-z0-9_]*(\.[A-Za-z][A-Za-z0-9_]*)+$ ]] ||
  fail "$file has no valid BRAND_PACKAGE_NAME."
[[ "$package" != "org.example.app" ]] || fail "$file still has the template's package name."
if [[ "$package" == "org.pecha.app" && "$brand" != "webuddhist" ]]; then
  fail "$file uses WeBuddhist's package name."
fi

echo "BRAND_FILE=${file}"
echo "APP_NAME=${name}"
echo "PACKAGE_NAME=${package}"
