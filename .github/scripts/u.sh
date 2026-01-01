#!/bin/bash
set -euo pipefail
case "$(uname -s)-$(uname -m)" in
Darwin-arm64)
	f=.autoci/bin/autoci_darwin_arm64
	h=fdb4ba8d1f70d9023f4236e874c17290e9c9101071fba5527ae3cfeb6c5af35d
	;;
Linux-x86_64)
	f=.autoci/bin/autoci_linux_amd64
	h=e22d543e4edf323c59f2128d301b1bbbdbc7ddddace11152b82456f1dad9b54c
	;;
*)
	echo "::error::no autoci binary for $(uname -s)-$(uname -m)"
	exit 1
	;;
esac
: "${RUNNER_TEMP:?}" "${GITHUB_PATH:?}"
if [ -z "${AUTOCI_KEY:-}" ]; then
	echo "::error::the secret AUTOCI_KEY is not set"
	exit 1
fi
b="$RUNNER_TEMP/ab"
mkdir -p "$b"
cp "$f" "$b/autoci"
if command -v sha256sum > /dev/null 2>&1; then
	got=$(sha256sum "$b/autoci" | cut -d ' ' -f 1)
else
	got=$(shasum -a 256 "$b/autoci" | cut -d ' ' -f 1)
fi
if [ "$got" != "$h" ]; then
	rm -f "$b/autoci"
	echo "::error::the autoci binary does not match its pin"
	exit 1
fi
chmod 700 "$b/autoci"
echo "$b" >> "$GITHUB_PATH"
AUTOCI_KEY=$(printf '%s' "$AUTOCI_KEY" | tr -d '\r\n')
export AUTOCI_KEY
mkdir -p "$RUNNER_TEMP/steps"
log="$RUNNER_TEMP/steps/unlock.log"
: > "$log"
set +e
"$b/autoci" unlock -quiet -no-remote 2>&1 | while IFS= read -r l; do
	case $l in
	::add-mask::*) printf '%s\n' "$l" ;;
	*) printf '%s\n' "$l" >> "$log" ;;
	esac
done
rc=${PIPESTATUS[0]}
set -e
if [ "$rc" != 0 ]; then
	echo "::error::unlock failed (exit $rc)"
	exit 1
fi
echo "unlocked"
