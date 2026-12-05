#!/bin/bash
# Run a 4D project headlessly with tool4d and print every line of output.
#
#   dev/run4d.sh <startup-method> [extra tool4d flags...]
#
# Environment traps this wrapper works around (see FINDINGS.md):
#   * tool4d blocks in open() when it has no controlling terminal, so every run
#     goes through `script -q` (pseudo-tty).
#   * a tool4d left behind by an aborted run keeps the project locked and the
#     next launch waits for it, so stale processes are cleared first.
#   * ORDA needs an open data file: --dataless leaves ds.* Null
#     ([-10716] Object or Collection Expected), so a data file is created /
#     reused under Project/Data unless DATALESS=1 is set.
#
# Variables: TOOL4D, RUN_TIMEOUT (seconds), DATALESS=1, FRESH=1 (drop the data
# file first), PROJECT.
set -uo pipefail

METHOD="${1:?startup method required}"
shift 1
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PROJECT="${PROJECT:-$ROOT/Project/FMP_Health.4DProject}"
TOOL4D="${TOOL4D:-/Applications/4D 21.2 LTS (100695)/tool4d.app/Contents/MacOS/tool4d}"
LIMIT="${RUN_TIMEOUT:-180}"

DATA_DIR="$ROOT/Project/Data"
DATA_FILE="$DATA_DIR/FMP_Health.4DD"

pkill -9 -f "tool4d.*$(basename "$PROJECT")" 2>/dev/null
sleep 1

FLAGS=(--skip-onstartup "--startup-method=$METHOD" "--project=$PROJECT")
if [ "${DATALESS:-0}" = "1" ]; then
	FLAGS+=(--dataless)
else
	if [ "${FRESH:-0}" = "1" ]; then
		rm -rf "$DATA_DIR"
	fi
	mkdir -p "$DATA_DIR"
	FLAGS+=(--data "$DATA_FILE" --create-data)
fi

timeout "$LIMIT" script -q /dev/null "$TOOL4D" "${FLAGS[@]}" "$@" 2>&1 | tr -d '\004'
exit "${PIPESTATUS[0]}"
