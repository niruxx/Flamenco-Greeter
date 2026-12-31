#!/bin/sh
# Build the package from this checkout into dist/.
# Runtime dependencies (flamenco-shell, greetd…) aren't needed to build, so they aren't checked.
set -e
cd "$(dirname "$0")"
. ./PKGBUILD
out=../../dist
makepkg -f --cleanbuild --nodeps
mkdir -p "$out"
mv -f "$pkgname-${epoch:+$epoch:}$pkgver-$pkgrel-any.pkg.tar.zst" "$out/$pkgname-$pkgver-$pkgrel-any.pkg.tar.zst"
rm -rf src pkg
ls -la "$out/$pkgname-$pkgver-$pkgrel"-*.pkg.tar.zst
