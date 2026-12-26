#!/usr/bin/env bash
set -euo pipefail
in=${1:?}
id=${GITHUB_SHA:0:12}
out="$RUNNER_TEMP/out"
new="$RUNNER_TEMP/new"
keep=4
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
rm -rf "$out" "$new"
mkdir -p "$out" "$new/runs"
if git fetch -q --depth=1 origin b-out 2> /dev/null; then
  git archive FETCH_HEAD | tar -x -C "$out"
fi
touch "$new/INDEX"
if [ -f "$out/INDEX" ]; then
  grep -v "^$id " "$out/INDEX" | tail -n $((keep - 1)) > "$new/INDEX" || true
fi
while read -r old _; do
  for f in "$out/runs/$old".*; do
    if [ -f "$f" ]; then cp "$f" "$new/runs/"; fi
  done
done < "$new/INDEX"
n=0
while IFS= read -r f; do
  case ${f##*/} in
    r.aci) cp "$f" "$new/runs/$id.r"; n=$((n + 1)) ;;
    run.aci) cp "$f" "$new/runs/$id.l"; n=$((n + 1)) ;;
  esac
done < <(find "$in" -type f 2> /dev/null)
echo "$id $(date -u '+%Y-%m-%dT%H:%MZ') ${RESULT:-unknown} $n" >> "$new/INDEX"
git -C "$new" init -q -b x
git -C "$new" config user.name 'github-actions[bot]'
git -C "$new" config user.email '41898282+github-actions[bot]@users.noreply.github.com'
git -C "$new" add -A -f
git -C "$new" commit -q -m update
git fetch -q "$new" x
for i in 1 2 3; do
  if git push -q --force origin FETCH_HEAD:refs/heads/b-out 2> /dev/null; then
    echo stored
    exit 0
  fi
  sleep $((i * 5))
done
echo "::error::store failed"
exit 1
