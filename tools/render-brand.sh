#!/bin/bash
# Renders the PNG brand assets from their SVG sources in docs/assets. Re-run after editing an SVG.
set -euo pipefail
A="$(cd "$(dirname "$0")/.." && pwd)/docs/assets"
command -v rsvg-convert > /dev/null || { echo "render-brand: needs rsvg-convert (brew install librsvg, or apt install librsvg2-bin)" >&2; exit 1; }
rsvg-convert -w 32 -h 32 "$A/favicon.svg" -o "$A/favicon-32.png"
rsvg-convert -w 180 -h 180 "$A/favicon.svg" -o "$A/apple-touch-icon.png"
rsvg-convert -w 1280 -h 640 "$A/social-preview.svg" -o "$A/social-preview.png"
echo "render-brand: wrote favicon-32.png, apple-touch-icon.png, social-preview.png"
