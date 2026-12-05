#!/usr/bin/env bash
# Regenerate every PNG in apps/roku/images from the SVG sources.
set -euo pipefail
cd "$(dirname "$0")"

OUT=..
ICONS=(
  icon_play icon_pause icon_rewind30 icon_forward30 icon_prev icon_next
  icon_chapters icon_chevron_left icon_chevron_right icon_home icon_library
  icon_settings icon_logout icon_headphones icon_book icon_warning icon_check
  icon_refresh icon_clock
)

for name in "${ICONS[@]}"; do
  rsvg-convert -w 48 -h 48 "${name}.svg" -o "${OUT}/${name}.png"
done

# Player controls are specified at 60x60.
for name in icon_play icon_pause icon_rewind30 icon_forward30 icon_prev icon_next icon_chapters; do
  rsvg-convert -w 60 -h 60 "${name}.svg" -o "${OUT}/${name}_60.png"
done

rsvg-convert -w 24  -h 24  rounded_8.svg         -o "${OUT}/rounded_8.png"
rsvg-convert -w 16  -h 160 grad_vert.svg         -o "${OUT}/grad_vert.png"
rsvg-convert -w 48  -h 48  spinner_arc.svg       -o "${OUT}/spinner_arc.png"
rsvg-convert -w 300 -h 300 placeholder_cover.svg -o "${OUT}/placeholder_cover.png"
