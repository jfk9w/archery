# luci-app-sing-box

OpenWrt 25.12 on aarch64_cortex-a53. The [signed feed](../../README.md#openwrt-2512)
contains the app and its dependencies. Use this on a trusted LAN with LuCI
over HTTP. This version does not embed HTTP content in HTTPS pages.

## Setup

The gateway expects a static IPv4 address in `network.lan.ipaddr`, a
`br-lan` device and a standard LuCI cookie path. Set the following
service in the subscribed sing-box JSON, substituting a random secret.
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

Install with `apk add luci-app-sing-box`. Log in to LuCI again after the
installation so that rpcd grants the new permissions. Visit **Services →
sing-box**. Dashboard shows live status and groups, Settings manages the
service and subscription, and Logs shows recent sing-box log messages.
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
