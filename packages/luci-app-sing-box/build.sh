#!/bin/sh
set -eu
cd "$(dirname "$0")"
version=1.0.0-r1
rev=d6dfb9e652e1b6e9c34eb43d253cb5c33541081c
if [ "${1:-}" != package ]; then
	mkdir -p build
	curl -fsSL --retry 3 "https://codeload.github.com/SagerNet/sing-box-dashboard/tar.gz/$rev" -o build/ui.tar.gz
	echo '5c118887427a8b2d29957a25464ce8db20a1e9ca6a0bd738ab6e22a018922661  build/ui.tar.gz' | sha256sum -c -
	export GOTOOLCHAIN=go1.26.10 CGO_ENABLED=0
	go test main.go main_test.go
	export GOOS=linux GOARCH=arm64
	go build -trimpath -buildvcs=false -ldflags '-s -w' -o build/gateway main.go
	exit 0
fi
[ "$(id -u)" = 0 ] || exit 1
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT
chmod 755 "$root"
base="$root/usr/share/luci-app-sing-box"
install -d "$base/dashboard"
tar -xzf build/ui.tar.gz --strip-components=1 --no-same-owner -C "$base/dashboard"
chmod -R go-w "$base/dashboard"
sed -i 's|<script id="vite-plugin-pwa:register-sw"[^>]*></script>||; /<head>/a\    <script src="./connect.js"></script>' "$base/dashboard/index.html"
grep -q 'src="./connect.js"' "$base/dashboard/index.html"
install -m644 connect.js "$base/dashboard/"
install -m644 session.uc "$base/"
install -Dm755 build/gateway "$root/usr/sbin/luci-sing-box"
install -Dm755 control "$root/usr/libexec/luci-sing-box"
install -Dm755 init "$root/etc/init.d/luci-sing-box"
install -Dm644 menu.json "$root/usr/share/luci/menu.d/luci-app-sing-box.json"
install -Dm644 acl.json "$root/usr/share/rpcd/acl.d/luci-app-sing-box.json"
install -Dm644 rpc.uc "$root/usr/share/rpcd/ucode/luci.sing-box"
for view in dashboard settings logs; do
	install -Dm644 "$view.js" "$root/www/luci-static/resources/view/sing-box/$view.js"
done
find "$root" -exec touch -d "@${SOURCE_DATE_EPOCH:-0}" {} +
"${APK:-apk}" mkpkg --files "$root" --output "luci-app-sing-box-$version.apk" \
	--script post-install:post-install --script post-upgrade:post-install --script pre-deinstall:pre-deinstall \
	--info name:luci-app-sing-box --info "version:$version" --info arch:aarch64_cortex-a53 \
	--info 'description:LuCI session bridge and administration for sing-box' \
	--info 'maintainer:Igor Kulkov <arch.i@sonc.top>' --info license:GPL-3.0-or-later \
	--info 'depends:luci-base rpcd-mod-ucode sing-box-nano sing-box-autoconf'
