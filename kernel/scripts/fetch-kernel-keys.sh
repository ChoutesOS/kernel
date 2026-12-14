#!/usr/bin/env bash
# Imports the public PGP keys of the Linux stable maintainers, which makepkg needs to check the
# kernel.org tarball's signature. Tries several sources, with retries, because one network fetch
# can time out in CI. makepkg still checks the full fingerprints in the PKGBUILD's validpgpkeys,
# so a key from any of these sources is only trusted if it is the right key.
set -uo pipefail
fprs=(ABAF11C65A2970B130ABE3C479BE3E4300411886 647F28654894E3BD457199BE38DBBDC86092693E)
have() { gpg --batch --list-keys "$1" >/dev/null 2>&1; }
for try in 1 2 3; do
  missing=0
  for f in "${fprs[@]}"; do
    have "$f" && continue
    short="${f: -16}"
    timeout 60 curl -fsSL --retry 2 "https://git.kernel.org/pub/scm/docs/kernel/pgpkeys.git/plain/keys/$short.asc" | gpg --batch --import 2>/dev/null
    have "$f" || timeout 60 gpg --batch --keyserver hkps://keyserver.ubuntu.com --recv-keys "$f" 2>/dev/null
    have "$f" || timeout 60 gpg --batch --keyserver hkps://keys.openpgp.org --recv-keys "$f" 2>/dev/null
    have "$f" || timeout 60 gpg --batch --auto-key-locate clear,wkd --locate-keys torvalds@kernel.org gregkh@kernel.org >/dev/null 2>&1
    have "$f" || missing=1
  done
  [ "$missing" = 0 ] && { echo "ok    kernel.org signing keys imported"; exit 0; }
  sleep $((try * 20))
done
echo "could not fetch the kernel.org signing keys" >&2; exit 1
