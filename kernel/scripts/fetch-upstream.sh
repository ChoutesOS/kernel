#!/usr/bin/env bash
# Clones every pinned upstream into <dir> at its exact commit and fails on any mismatch.
# Usage: kernel/scripts/fetch-upstream.sh <dir> [name ...]
set -euo pipefail
here="$(cd "$(dirname "$0")/../.." && pwd)"
dir="${1:?target dir}"; shift || true
mkdir -p "$dir"
while read -r name url ref commit _; do
  case "$name" in ''|'#'*) continue ;; esac
  [ $# -gt 0 ] && ! printf '%s\n' "$@" | grep -qx "$name" && continue
  dst="$dir/$name"
  if [ ! -d "$dst/.git" ]; then
    git init -q "$dst"; git -C "$dst" remote add origin "$url"
  fi
  # Shallow fetch of the exact commit when the server allows it, else of the ref.
  git -C "$dst" fetch -q --depth 1 origin "$commit" 2>/dev/null || git -C "$dst" fetch -q --depth 1 origin "$ref"
  git -C "$dst" -c advice.detachedHead=false checkout -q FETCH_HEAD
  got="$(git -C "$dst" rev-parse HEAD)"
  [ "$got" = "$commit" ] || { echo "fetch-upstream: $name is $got, pinned $commit" >&2; exit 1; }
  echo "fetch-upstream: $name $commit ok"
done < "$here/upstream/UPSTREAM.lock"
