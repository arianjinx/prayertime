#!/usr/bin/env bash
# scripts/bundle.sh runs this before it signs the app: $1 is the app.
set -euo pipefail

mkdir -p "$1/Contents/Resources/sounds"
cp apps/app/assets/sounds/*.m4a "$1/Contents/Resources/sounds/"
