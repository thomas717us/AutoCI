#!/usr/bin/env bash
set -euo pipefail
want_version="${AUTOCI_VERSION:-}"
module="${AUTOCI_MODULE:-github.com/autoci/autoci/cmd/autoci}"
case "$(uname -s)" in
  Linux*)   goos=linux ;;
  Darwin*)  goos=darwin ;;
  MINGW*|MSYS*|CYGWIN*) goos=windows ;;
  *)        goos="$(uname -s | tr '[:upper:]' '[:lower:]')" ;;
esac
case "$(uname -m)" in
  x86_64|amd64) goarch=amd64 ;;
  arm64|aarch64) goarch=arm64 ;;
  *) goarch="$(uname -m)" ;;
esac
ext=""
[ "$goos" = "windows" ] && ext=".exe"
bindir="$(pwd)/.autoci/runner-bin"
mkdir -p "$bindir"
committed=".autoci/bin/autoci_${goos}_${goarch}${ext}"
vendored=""
if [ -d "tools/autoci" ]; then
  vendored="tools/autoci"
elif [ -n "${GITHUB_WORKSPACE:-}" ] && [ -d "$GITHUB_WORKSPACE/tools/autoci" ]; then
  vendored="$GITHUB_WORKSPACE/tools/autoci"
fi
if [ -f "$committed" ]; then
  cp "$committed" "$bindir/autoci$ext"
  chmod +x "$bindir/autoci$ext"
elif [ -n "$vendored" ]; then
  ( cd "$vendored" && GOWORK=off go build -trimpath -ldflags "-s -w" -o "$bindir/autoci$ext" ./cmd/autoci )
else
  if [ -z "$want_version" ] || [ "$want_version" = "latest" ]; then
    echo "autoci: refusing to install an unpinned version" >&2
    exit 1
  fi
  GOBIN="$bindir" go install "$module@$want_version"
fi
echo "$bindir" >> "$GITHUB_PATH"
"$bindir/autoci$ext" version
