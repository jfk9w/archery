#!/bin/sh
set -eu
cd "$(dirname "$0")"
version=1.14.4
revision=1
openwrt=e3f8990d8a89b99b74ec5e2d02b7c4ea7cf6a9bd
mkdir -p build
cd build

fetch() {
	curl -fsSL --retry 3 "$1" -o "$2"
	echo "$3  $2" | sha256sum -c -
}

if [ "${1:-}" != package ]; then
	fetch "https://codeload.github.com/SagerNet/sing-box/tar.gz/refs/tags/v$version" \
		"sing-box-$version.tar.gz" 0958ccd23b1ea9a141d715d15478b1e040fd04bcca19d8ff5529636b1b753e18
	fetch "https://raw.githubusercontent.com/openwrt/packages/$openwrt/net/sing-box/files/sing-box.init" \
		init 24670393ea740833b280925f38e4ee529364f4c22c29539ad26264da2337cfc5
	tar -xzf "sing-box-$version.tar.gz"
	cd "sing-box-$version"
	export GOTOOLCHAIN=go1.26.10 GOOS=linux GOARCH=arm64 CGO_ENABLED=0
	go build -mod=readonly -trimpath -buildvcs=false \
		-tags with_clash_api,badlinkname,tfogo_checklinkname0 \
		-ldflags "-s -w -checklinkname=0 -X github.com/sagernet/sing-box/constant.Version=$version" \
		-o ../sing-box ./cmd/sing-box
	go version -m ../sing-box | grep -q 'GOARCH=arm64'
	exit 0
fi

[ "$(id -u)" = 0 ] || { echo "Run the package step under fakeroot" >&2; exit 1; }
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
chmod 755 "$root"
install -Dm755 sing-box "$root/usr/bin/sing-box"
install -Dm755 init "$root/etc/init.d/sing-box"
install -Dm600 ../config "$root/etc/config/sing-box"
install -Dm644 "sing-box-$version/LICENSE" "$root/usr/share/licenses/sing-box-nano/LICENSE"
install -d "$root/etc/sing-box" "$root/lib/upgrade/keep.d"
echo '/etc/sing-box/' > "$root/lib/upgrade/keep.d/sing-box"
find "$root" -exec touch -d "@${SOURCE_DATE_EPOCH:-0}" {} +
"${APK:-apk}" mkpkg --files "$root" --output "../sing-box-nano-$version-r$revision.apk" \
	--info name:sing-box-nano --info "version:$version-r$revision" --info arch:aarch64_cortex-a53 \
	--info 'description:Compact ARM64 sing-box with system TUN and Clash API for OpenWrt' \
	--info 'maintainer:Igor Kulkov <arch.i@sonc.top>' --info license:GPL-3.0-or-later \
	--info "provides:sing-box=$version-r$revision" --info 'replaces:sing-box sing-box-tiny' \
	--info 'depends:ca-bundle kmod-inet-diag kmod-tun'
