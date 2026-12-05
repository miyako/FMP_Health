#!/bin/bash
# Run every quality gate the project has, in the order that fails fastest.
#
#   1. tool4d-lsp-stdio validate   -- every .4dm, 0 diagnostics expected
#   2. catalog DTD                 -- Project/Sources/catalog.4DCatalog
#   3. form schema                 -- every .4DForm against the 4D Form schema
#   4. form_audit.py               -- per-object rules (multiline, fill, columns)
#   5. form_layout_calc.py         -- visual boxes: focus rings must not collide
#   6. test_all                    -- behavioural acceptance test, 27 assertions
#
# Usage: ./dev/check.sh [--no-test]
set -uo pipefail
cd "$(dirname "$0")/.."

TOOL4D=${TOOL4D:-"/Applications/4D 21.2 LTS (100695)/tool4d.app/Contents/MacOS/tool4d"}
SKILLS=.agents/skills
status=0

note() { printf '\n\033[1m== %s\033[0m\n' "$*"; }
fail() { printf 'FAIL: %s\n' "$*"; status=1; }
skip() { printf 'SKIP: %s\n' "$*"; }
# ./tools/ is gitignored: a fresh clone has no helper binaries until the 4dtools
# skill provisions them, so a missing tool skips its gate instead of failing it.
have() { [ -x "$1" ]; }

note "1. 4D language validation"
if ! have ./tools/4dlsp/tool4d-lsp-stdio; then
	skip "./tools/4dlsp/tool4d-lsp-stdio is missing (provision ./tools with the 4dtools skill)"
else
	out=$(timeout 300 script -q /dev/null ./tools/4dlsp/tool4d-lsp-stdio validate \
		$(find Project/Sources -name "*.4dm" | sort) \
		--project "$PWD/Project/FMP_Health.4DProject" 2>&1 | tr -d '\004')
	count=$(printf '%s\n' "$out" | grep -cE "error|warning")
	if [ "$count" -eq 0 ]; then echo "0 diagnostics"; else printf '%s\n' "$out" | grep -E "error|warning" | head -20; fail "$count diagnostics"; fi
fi

note "2. catalog DTD"
if ! have ./tools/4dcatalog/xmllint; then
	skip "./tools/4dcatalog/xmllint is missing (provision ./tools with the 4dtools skill)"
elif ./tools/4dcatalog/xmllint --noout --nonet --dtdvalid "$SKILLS/../schemas/4dcatalog/base.dtd" Project/Sources/catalog.4DCatalog 2>/dev/null; then
	echo "catalog ok"
else
	fail "catalog"
fi

note "3. form schema"
if ! have ./tools/4dform/boon; then
	skip "./tools/4dform/boon is missing (provision ./tools with the 4dtools skill)"
fi
for f in Project/Sources/Forms/*/form.4DForm; do
	have ./tools/4dform/boon || break
	if ./tools/4dform/boon "$SKILLS/../schemas/4dform/formsSchema.json" "$f" >/dev/null 2>&1; then
		echo "ok $(basename "$(dirname "$f")")"
	else
		fail "$f"
	fi
done

note "4. form audit"
if [ ! -f "$SKILLS/4dform/scripts/form_audit.py" ]; then
	skip "$SKILLS is not checked out (git submodule update --init)"
fi
audit=$(python3 "$SKILLS/4dform/scripts/form_audit.py" Project/Sources/Forms/*/form.4DForm 2>&1 || echo "")
printf '%s\n' "$audit" | tail -1
if printf '%s\n' "$audit" | grep -q "FINDING"; then printf '%s\n' "$audit" | grep "FINDING" | head -10; fail "form audit"; fi

note "5. form layout"
for f in Project/Sources/Forms/*/form.4DForm; do
	[ -f "$SKILLS/4dform/scripts/form_layout_calc.py" ] || { skip "$SKILLS is not checked out"; break; }
	overlaps=$(python3 "$SKILLS/4dform/scripts/form_layout_calc.py" --form "$f" --live 2>&1 \
		| sed -n '/VISUAL OVERLAPS/,/^$/p' \
		| grep -v "VISUAL OVERLAPS\|^───\|^$\|^ *none *$" | sed 's/^ *//')
	if [ -n "$overlaps" ]; then printf '%s: %s\n' "$(basename "$(dirname "$f")")" "$overlaps"; fail "layout $f"; else echo "ok $(basename "$(dirname "$f")")"; fi
done

if [ "${1:-}" != "--no-test" ]; then
	note "6. acceptance test"
	out=$(./dev/run4d.sh test_all 2>&1 | tr -d '\004')
	summary=$(printf '%s\n' "$out" | grep -o "SUMMARY.*")
	echo "${summary:-no summary line}"
	printf '%s\n' "$out" | grep -o "FAIL [^(]*([^)]*)" || true
	case "$summary" in
		*"fail=0") ;;
		*) fail "acceptance test" ;;
	esac
fi

note "result"
if [ "$status" -eq 0 ]; then echo "all gates passed"; else echo "some gates failed"; fi
exit "$status"
