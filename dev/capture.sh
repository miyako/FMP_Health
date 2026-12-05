#!/bin/bash
# Take the five README screenshots with the full 4D application.
#
# 4D must run WITHOUT --headless and without tool4d: only the GUI build has the
# form rendering and screenshot machinery (FORM SCREENSHOT). The chain installed
# in Project/Sources/Methods is the one shipped by the 4dcli skill:
#   dialog_screenshot_with_data  --user-param "FormName:Page:lang:factory:path"
#     -> goto_page_then_screenshot (one requeue so the page change is rendered)
#       -> screenshot_and_accept   (FORM SCREENSHOT, WRITE PICTURE FILE, ACCEPT, QUIT 4D)
#
# Capture_form is the factory: only MemberDetail needs data before its On Load
# (Form.personID); the other forms initialise themselves.
#
# Usage: ./dev/capture.sh [output-dir]
set -uo pipefail
cd "$(dirname "$0")/.."

OUT=${1:-output/caps}
FOURD=${FOURD:-"/Applications/4D 21.2 LTS (100695)/4D.app/Contents/MacOS/4D"}
PROJECT="$PWD/Project/FMP_Health.4DProject"
DATA="$PWD/Project/Data/FMP_Health.4DD"

mkdir -p "$OUT"

# A force-killed 4D leaves the project locked and the next launch comes up in
# design mode with a modal dialog, which blocks the screenshot run forever.
pkill -9 -f "MacOS/4D" 2>/dev/null
sleep 1

for FORM in Menu Members MemberDetail Settings About; do
	LOW=$(echo "$FORM" | tr 'A-Z' 'a-z')
	timeout 60 script -q /dev/null "$FOURD" \
		--project="$PROJECT" --data="$DATA" \
		--skip-onstartup \
		--startup-method=dialog_screenshot_with_data \
		--user-param "$FORM:1::Capture_form:$PWD/$OUT/$LOW.png" >/dev/null 2>&1
	echo "$LOW -> $OUT/$LOW.png (rc=$?)"
done

ls -l "$OUT"
