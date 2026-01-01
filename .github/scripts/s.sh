#!/bin/bash
set -uo pipefail
b="${RUNNER_TEMP:-}/ab/autoci"
[ -x "$b" ] || exit 0
AUTOCI_KEY=$(printf '%s' "${AUTOCI_KEY:-}" | tr -d '\r\n')
export AUTOCI_KEY
"$b" scrub -all -quiet -no-remote 2>&1 | while IFS= read -r l; do
	case $l in ::add-mask::*) printf '%s\n' "$l" ;; esac
done
rc=${PIPESTATUS[0]}
if [ "$rc" = 0 ]; then
	echo "scrubbed"
else
	echo "::warning::scrub ended with exit $rc"
fi
exit 0
