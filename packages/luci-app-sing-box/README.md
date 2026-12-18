# luci-app-sing-box

OpenWrt 25.12 on aarch64_cortex-a53. The [signed feed](../../README.md#openwrt-2512)
contains the app. Use this on a trusted LAN with LuCI
over HTTP. This version does not embed HTTP content in HTTPS pages.

## Setup

Install `luci-app-sing-box` with your preferred provider of `sing-box`.
The stock `sing-box`, `sing-box-tiny` and Archery's `sing-box-nano` all
satisfy the dependency. For example, run `apk add sing-box-tiny luci-app-sing-box`
on a fresh router. Keep an existing compatible provider when upgrading.

Settings and Logs work independently of the Dashboard. Dashboard requires
the native API introduced in sing-box 1.14. Earlier versions show a notice.
The gateway expects a static IPv4 address in `network.lan.ipaddr`, a
`br-lan` device and a standard LuCI cookie path. Add the following service
to the JSON selected by `sing-box.main.conffile`, substituting a random secret.
Keep the JSON readable only by the service administrator. Do not configure
an external Dashboard listener.

```json
{
  "services": [{
    "type": "api",
    "listen": "127.0.0.1",
    "listen_port": 9090,
    "secret": "<replace with a unique random value>"
  }]
}
```

Log in to LuCI again after the
installation so that rpcd grants the new permissions. Visit **Services →
sing-box**. Dashboard shows live status and groups, Settings manages the
service, and Logs shows recent sing-box log messages.

## Optional subscription

Install `sing-box-autoconf` to show the subscription section in Settings.
Reload the page after installing or removing it. A stopped updater still
appears so that you can enable it. Removing it leaves the local sing-box
configuration in use and hides the subscription controls.
Settings shows the current subscription URL only to users with write access.
The URL contains a credential. Leave it blank to retain the stored URL.

## Access and updates

The gateway listens on the LAN IPv4 address on port 9091. The iframe
uses the LuCI HTTP session cookie under `/cgi-bin/luci/`. Only authenticated
sessions with write access to the `luci-app-sing-box` group can use the
gateway. Treat this permission as administrative access because it includes
replacing the router's subscription. HTTP transmits session cookies in
cleartext. Do not expose LuCI or the gateway to untrusted networks.

The gateway reads the secret from the configured JSON, forwards gRPC-Web
requests to the loopback API and checks open streams every ten seconds.
The embedded upstream Dashboard assets are pinned to a SHA-256 verified
archive. The package disables PWA registration and sets the local gateway
as the active server. Bidirectional WebSocket tools for optional features
such as Tailscale SSH are outside this build.

## Build

Run `./build.sh` as an unprivileged user with Go 1.26.10, then run
`fakeroot ./build.sh package` using apk-tools 3. For static apk-tools use
`APK=/absolute/path/to/apk.static podman unshare ./build.sh package`.
Bump the revision for each change. The upstream Dashboard source for
this release is [8dc3deb](https://github.com/SagerNet/sing-box-dashboard/tree/8dc3deb770cb39bdb53724bff84b687c68b7d4a7).
