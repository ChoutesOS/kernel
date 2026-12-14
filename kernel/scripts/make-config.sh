#!/usr/bin/env bash
# Builds the single Choutes Kernel config in a prepared kernel tree.
# Usage: kernel/scripts/make-config.sh <kernel-tree> [output-config]
#   base   : kernel/config/base/config-cachyos-7.3.x86_64 (CachyOS, pinned in upstream/UPSTREAM.lock)
#   overlay: kernel/config/choutes.config
# The tree must already have kernel/patches/<series>/ applied (kernel/scripts/apply-patches.sh).
set -euo pipefail
here="$(cd "$(dirname "$0")/../.." && pwd)"
tree="${1:?kernel tree}"; out="${2:-}"
cd "$tree"
cp "$here/kernel/config/base/config-cachyos-7.3.x86_64" .config
# -m: merge only; olddefconfig below resolves dependencies with the real toolchain.
KCONFIG_CONFIG=.config scripts/kconfig/merge_config.sh -m .config "$here/kernel/config/choutes.config" >/dev/null
make -s LLVM=1 olddefconfig
# Every value set in the overlay must survive olddefconfig, or the overlay is wrong for this tree.
bad=0
while IFS= read -r line; do
  case "$line" in
    CONFIG_*=*) sym="${line%%=*}"
                got="$(grep -E "^${sym}=" .config || echo "# ${sym} is not set")"
                [ "$got" = "$line" ] || { echo "make-config: $line -> $got" >&2; bad=1; } ;;
    "# CONFIG_"*" is not set") sym="${line#\# }"; sym="${sym%% *}"
                if grep -qE "^${sym}=" .config; then echo "make-config: $line -> $(grep -E "^${sym}=" .config)" >&2; bad=1; fi ;;
  esac
done < "$here/kernel/config/choutes.config"
[ "$bad" = 0 ] || { echo "make-config: overlay values were changed by Kconfig (see above)" >&2; exit 1; }
[ -n "$out" ] && cp .config "$out"
echo "make-config: ok"
