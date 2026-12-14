# linux-choutes-headers

Built by the top-level `PKGBUILD` as a split package. It installs
`/usr/lib/modules/<release>/build` (and `/usr/src/linux-choutes`) for DKMS and other out-of-tree
modules. It never contains a private key: DKMS modules are signed on the user's own computer with
their own Machine Owner Key (see `secure-boot/documentation/secure-boot.md`). The `package()`
function fails the build if a `*.pem` or `signing_key*` file ever reaches this package.
