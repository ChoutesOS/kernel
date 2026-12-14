# Refreshing the patch series for a new kernel

1. Bump the pins in `upstream/UPSTREAM.lock` (stable tag, CachyOS tag `cachyos-<ver>-1`, tkg commit).
2. CachyOS topics: for each topic branch `7.x/<topic>`, list its files
   (`git diff <base> refs/cachy/<topic> --name-only`) and regenerate
   `git diff --no-renames --binary v<ver> cachyos-<ver>-1 -- <files>` into `10xx-cachyos-<topic>.patch`.
   After applying all topics, `git diff cachyos-<ver>-1` must be empty except `tag-release.sh`.
3. linux-tkg pieces: re-apply each `20xx` patch; refresh with `git format-patch --zero-commit`
   keeping the author; drop pieces that are now upstream or in CachyOS and update the manifest.
4. `kernel/scripts/apply-patches.sh <clean tree>` must apply every patch; then
   `kernel/scripts/make-config.sh <tree> kernel/config/config.x86_64` and
   `kernel/scripts/verify-config.sh kernel/config/config.x86_64`.
5. `sha256sum *.patch > SHA256SUMS` in the series folder; update the PKGBUILD `pkgver` and the
   kernel.org sha256 (from kernel.org's signed `sha256sums.asc`).
6. Push to a branch: the CI workflow builds, boots and tests; nothing is published.
