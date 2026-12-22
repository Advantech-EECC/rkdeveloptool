# Packages an already built binary; see build-packages.sh.
%global debug_package %{nil}
%global _build_id_links none

Name:           rkdeveloptool
Version:        %{pkg_version}
Release:        1
Summary:        Read and write Rockchip devices over USB
License:        GPL-2.0-or-later
URL:            https://github.com/Advantech-EECC/rkdeveloptool

%description
rkdeveloptool talks to Rockchip SoCs in Maskrom or Loader mode (rockusb)
to download loaders and to read and write their storage.

%install
mkdir -p %{buildroot}
cp -a %{staging}/. %{buildroot}/

%files
/usr/bin/rkdeveloptool
/usr/lib/udev/rules.d/99-rk-rockusb.rules
%doc /usr/share/doc/rkdeveloptool/Readme.txt
%license /usr/share/licenses/rkdeveloptool/license.txt
