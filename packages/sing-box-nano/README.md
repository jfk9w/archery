# sing-box-nano

An unofficial build of unmodified sing-box 1.14.4 for OpenWrt 25.12
on aarch64_cortex-a53. The package provides `sing-box` and uses OpenWrt's
standard init script. The default UCI configuration is disabled. Install
your own JSON configuration and select it with `sing-box.main.conffile`.

The only optional feature enabled is Clash API for compatibility with the
local Podkop profile. Use the system TUN stack. Features such as gVisor,
Hysteria2, uTLS and built-in WireGuard are omitted. Existing AmneziaWG
interfaces remain available through Linux.

## Installation

Follow the [feed setup](../../README.md#openwrt-2512). Back up
`/etc/config/sing-box` and `/etc/sing-box/` before replacing a package.
Inspect `apk add --simulate sing-box-nano` first. The local package manager
may need existing explicit pins on the original package removed first.
After installing, check the selected configuration and start the service.

```sh
apk add sing-box-nano
sing-box check -c "$(uci get sing-box.main.conffile)"
uci set sing-box.main.enabled=1
uci commit sing-box
/etc/init.d/sing-box enable
/etc/init.d/sing-box restart
```

## Building

Use Go 1.26.10 and apk-tools 3 with mkpkg. Run the build as an unprivileged
user, then assemble the package with root ownership under fakeroot.

```sh
./build.sh
fakeroot ./build.sh package
```

For a static apk-tools binary use `APK=/absolute/path/to/apk.static podman
unshare ./build.sh package`. The build fetches pinned upstream sources,
checks their SHA-256 digests and verifies module downloads using go.sum.
The [source archive](https://jfk9w.github.io/archery/openwrt/25.12/aarch64_cortex-a53/sing-box-1.14.4.tar.gz)
is published alongside the APK. Increment the revision in build.sh when
changing the package without changing the upstream version.
