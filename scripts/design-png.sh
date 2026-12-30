#!/usr/bin/env bash
# Keep docs/design/png/ in sync with docs/design/figcraft/countdown.figcraft.
#   scripts/design-png.sh sync   re-export every PNG and record the source hash
#   scripts/design-png.sh check  fail if the source changed since the last sync
# PNG bytes are not compared (renders can differ by machine); the .figcraft hash is.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

SRC=docs/design/figcraft/countdown.figcraft
OUT=docs/design/png
STAMP=$OUT/.source-sha256
CLI=${FIGCRAFT_CLI:-/Applications/FigCraft.app/Contents/MacOS/figcraft-cli}

# PNG file | frame name in the .figcraft file
MANIFEST='dashboard.png|Dashboard
dashboard-720.png|Dashboard 720 (stress: 4-digit hero)
dashboard-720-timed.png|Dashboard 720 (timed hero, collapsed clock)
empty-state.png|Dashboard empty
create-modal.png|Create modal
create-modal-import-error.png|Create modal / import error
edit-modal.png|Edit modal
hero-designs.png|Designs board'

hash() { shasum -a 256 "$SRC" | cut -d' ' -f1; }

case "${1:-check}" in
  check)
    if [ -f "$STAMP" ] && [ "$(cat "$STAMP")" = "$(hash)" ]; then exit 0; fi
    echo "design PNGs are stale: run scripts/design-png.sh sync and stage $OUT" >&2
    exit 1 ;;
  sync)
    while IFS='|' read -r png frame; do
      "$CLI" export "$SRC" --node "$frame" --out "$OUT/$png" --no-system-fonts >/dev/null
      echo "exported $png <- $frame"
    done <<< "$MANIFEST"
    hash > "$STAMP" ;;
  *) echo "usage: $0 sync|check" >&2; exit 2 ;;
esac
