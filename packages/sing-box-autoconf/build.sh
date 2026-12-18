#!/bin/sh
set -eu
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] || { echo "Use podman unshare for root-owned APK files" >&2; exit 1; }
root=$(mktemp -d)
chmod 755 "$root"
trap 'rm -rf "$root"' EXIT
install -Dm600 config "$root/etc/config/sing-box-autoconf"
install -Dm755 init "$root/etc/init.d/sing-box-autoconf"
install -Dm755 update "$root/usr/libexec/sing-box-autoconf"
find "$root" -exec touch -d "@${SOURCE_DATE_EPOCH:-0}" {} +
"${APK:-apk}" mkpkg --script pre-deinstall:pre-deinstall --files "$root" --output sing-box-autoconf-1.0.0-r2.apk \
	--info name:sing-box-autoconf --info version:1.0.0-r2 --info arch:noarch \
	--info 'description:Periodically refresh the OpenWrt sing-box configuration over HTTPS' \
	--info 'maintainer:Igor Kulkov <arch.i@sonc.top>' \
	--info 'depends:sing-box curl jsonfilter busybox'
