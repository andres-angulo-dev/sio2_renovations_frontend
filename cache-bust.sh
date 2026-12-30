#!/usr/bin/env bash
# cache-bust.sh — Version the main.dart.js URL inside a Flutter web bundle.
#
# Usage:
#   ./cache-bust.sh <web_dir>      # e.g. build/web, or a copy of it
#
# Why: Flutter web does NOT hash the main.dart.js filename, and visitors who
# cached it under the old "max-age=1y, immutable" header (served until
# 2026-08-31) keep that stale copy — for them, only a URL change forces a fresh
# download. Keep this step at least until those cache entries expire (~August 2027).
#
# What: appends ?v=<build id> to the main.dart.js references in
# flutter_bootstrap.js and index.html. The build id is the start of the SHA-256 of
# main.dart.js: it changes when the code changes, and only then. Do not use the
# .last_build_id of `flutter build web`: it stays the same from one version to the next.
#
# Used by this repo's deploy workflow (.github/workflows/deploy.yml) and by any
# manual upload path, so the patch exists in one place only.
#
# Guarded: aborts if the expected patterns are not found exactly once (e.g. after
# a Flutter upgrade changes the generated files, or if the bundle was already
# patched), so a broken patch never ships silently.

set -euo pipefail

WEB_DIR="${1:?usage: cache-bust.sh <web_dir>}"
BOOTSTRAP="$WEB_DIR/flutter_bootstrap.js"
INDEX="$WEB_DIR/index.html"
MAIN_JS="$WEB_DIR/main.dart.js"

# 1. Compute the build id (first 8 characters are enough to tell versions apart)
[[ -s "$MAIN_JS" ]] || { echo "ERROR: $MAIN_JS not found or empty" >&2; exit 1; }
BUILD_ID="$(sha256sum "$MAIN_JS" | cut -c1-8)"
echo "-- cache-busting main.dart.js with ?v=$BUILD_ID"

# 2. Each pattern must appear exactly once before patching
[[ "$(grep -c '"mainJsPath":"main.dart.js"' "$BOOTSTRAP")" == "1" ]] \
  || { echo "ERROR: mainJsPath pattern not found in flutter_bootstrap.js — Flutter output changed (or already patched), update this script." >&2; exit 1; }
[[ "$(grep -c 'href="main.dart.js"' "$INDEX")" == "1" ]] \
  || { echo "ERROR: preload pattern not found in index.html — Flutter output changed (or already patched), update this script." >&2; exit 1; }

# 3. Patch both entry files
sed -i "s|\"mainJsPath\":\"main.dart.js\"|\"mainJsPath\":\"main.dart.js?v=$BUILD_ID\"|" "$BOOTSTRAP"
sed -i "s|href=\"main.dart.js\"|href=\"main.dart.js?v=$BUILD_ID\"|" "$INDEX"

# 4. Post-patch check: both files must now reference the versioned URL
grep -q "main.dart.js?v=$BUILD_ID" "$BOOTSTRAP" && grep -q "main.dart.js?v=$BUILD_ID" "$INDEX" \
  || { echo "ERROR: cache-bust verification failed." >&2; exit 1; }
echo "   patched: flutter_bootstrap.js + index.html"
