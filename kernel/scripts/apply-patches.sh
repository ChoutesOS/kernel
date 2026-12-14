#!/usr/bin/env bash
# Applies the Choutes patch series to a clean kernel tree, stopping at the first failure.
# Usage: kernel/scripts/apply-patches.sh <kernel-tree> [series-dir]
# Each patch must apply with `patch -Np1` and no fuzz beyond patch's default; a failure is fatal,
# so that a refresh that silently drops a hunk is caught in CI.
set -euo pipefail
here="$(cd "$(dirname "$0")/../.." && pwd)"
tree="${1:?kernel tree}"; dir="${2:-$here/kernel/patches/7.3}"
cd "$tree"
n=0
while IFS= read -r p; do
  case "$p" in ''|'#'*) continue ;; esac
  if ! out="$(patch -Np1 --no-backup-if-mismatch -i "$dir/$p" 2>&1)"; then
    printf '%s\n' "$out" >&2; echo "apply-patches: FAILED at $p" >&2; exit 1
  fi
  if grep -q 'Hunk .* succeeded at .* with fuzz\|offset' <<<"$out"; then
    printf '%s\n' "$out" | grep -E 'fuzz|offset' | sed "s|^|apply-patches: note $p: |" >&2
  fi
  n=$((n+1))
done < "$dir/series"
echo "apply-patches: $n patches applied"
