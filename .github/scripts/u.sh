#!/bin/bash
set -euo pipefail
case "$(uname -s)-$(uname -m)" in
Darwin-arm64)
	f=.autoci/bin/autoci_darwin_arm64
	h=2d0886aa0900f0309d5f9d40256bf380279ac9b8bb646b3c8ee59833fea3f21c
	;;
Linux-x86_64)
	f=.autoci/bin/autoci_linux_amd64
	h=9fe9d2d62dcf592ca497979b6189b2b04e027cd6cd45b1b465792c4dc751b520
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
