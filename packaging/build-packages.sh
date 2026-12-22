#!/bin/bash
# Usage: build-packages.sh <built source dir> <output dir>
#
# Packs an already built rkdeveloptool as .tar.gz, .deb and .rpm for the
# architecture it runs on. Runs on Debian/Ubuntu; needs dpkg-dev and rpm.
# The udev rules come from the checkout this script is in, so rebuilding an
# older tag still ships the current rules.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$1" && pwd)
rules="$here/../99-rk-rockusb.rules"
mkdir -p "$2"
out=$(cd "$2" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

version=$("$src/rkdeveloptool" -v | awk '{print $NF}' | tr -d '\r')
deb_arch=$(dpkg --print-architecture)
case "$deb_arch" in
	amd64) arch=x86_64 ;;
	*) arch=$deb_arch ;;
esac
install -m 755 -s "$src/rkdeveloptool" "$work/rkdeveloptool"

# Files that are the same in the .deb and the .rpm
stage_common() {
	install -D -m 755 "$work/rkdeveloptool" "$1/usr/bin/rkdeveloptool"
	install -D -m 644 "$rules" "$1/usr/lib/udev/rules.d/99-rk-rockusb.rules"
	install -D -m 644 "$src/Readme.txt" "$1/usr/share/doc/rkdeveloptool/Readme.txt"
}

# .tar.gz
name="rkdeveloptool-$version-linux-$arch"
mkdir "$work/$name"
install -m 755 "$work/rkdeveloptool" "$work/$name/"
install -m 644 "$rules" "$src"/{license.txt,Readme.txt} "$work/$name/"
tar -C "$work" --owner=0 --group=0 -czf "$out/$name.tar.gz" "$name"

# .deb
deb="$work/deb"
stage_common "$deb"
install -D -m 644 "$src/license.txt" "$deb/usr/share/doc/rkdeveloptool/copyright"
# dpkg-shlibdeps insists on a debian/control in the current directory
mkdir "$work/debian"
touch "$work/debian/control"
depends=$(cd "$work" && dpkg-shlibdeps -O "$deb/usr/bin/rkdeveloptool" | sed -n 's/^shlibs:Depends=//p')
[ -n "$depends" ]
mkdir "$deb/DEBIAN"
cat > "$deb/DEBIAN/control" <<CONTROL
Package: rkdeveloptool
Version: $version-1
Architecture: $deb_arch
Maintainer: Advantech-EECC
Installed-Size: $(du -sk --exclude=DEBIAN "$deb" | cut -f1)
Depends: $depends
Section: utils
Priority: optional
Homepage: https://github.com/Advantech-EECC/rkdeveloptool
Description: Read and write Rockchip devices over USB
 rkdeveloptool talks to Rockchip SoCs in Maskrom or Loader mode (rockusb)
 to download loaders and to read and write their storage.
CONTROL
# xz, because Ubuntu's zstd default cannot be read by older Debian releases
dpkg-deb --root-owner-group -Zxz --build "$deb" "$out/rkdeveloptool_$version-1_$deb_arch.deb"

# .rpm
rpm="$work/rpm"
stage_common "$rpm"
install -D -m 644 "$src/license.txt" "$rpm/usr/share/licenses/rkdeveloptool/license.txt"
rpmbuild -bb --define "_topdir $work/rpmbuild" --define "pkg_version $version" \
	--define "staging $rpm" "$here/rkdeveloptool.spec"
cp "$work"/rpmbuild/RPMS/*/*.rpm "$out/"
