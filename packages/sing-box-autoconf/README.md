# sing-box-autoconf

OpenWrt 25.12 companion for the stock sing-box service. This standalone
noarch APK is built separately from the Arch Linux repository. It uses
OpenWrt ash, procd, UCI, ubus, jsonfilter, BusyBox flock and curl.

## Build and test

Use apk-tools 3 with mkpkg support. Run from this directory. The rootless
user namespace maps the build user's files to root in the APK.

```sh
APK=/absolute/path/to/apk.static podman unshare ./build.sh
tar cf - update test.sh | ssh root@router 'd=$(mktemp -d) || exit 1; tar xf - -C "$d" && sh "$d/test.sh" "$d/update"; rc=$?; rm -rf "$d"; exit $rc'
```

The test substitutes the download, UCI, process status and restart commands.
It validates sample files with the router's sing-box. The standalone local build is
unsigned. Verify its SHA-256 over a trusted connection before installing it.

## Configure

Start with a working local JSON file at the path set in
`sing-box.main.conffile`. Edit `/etc/config/sing-box-autoconf` as root.
Keep the file mode at 0600. The URL can contain credentials. Use only a
trusted HTTPS endpoint that returns the complete configuration directly.

```uci
config subscription 'main'
    option enabled '1'
    option url 'https://example.org/s/REPLACE_ME/1.14'
    option interval '3600'
```

```sh
/etc/init.d/sing-box-autoconf enable
/etc/init.d/sing-box-autoconf restart
logread -e sing-box-autoconf
```

The service checks immediately, then waits 60 to 604800 seconds between
checks. Run `/usr/libexec/sing-box-autoconf` for one check. Stop and disable
the companion service to keep the current local configuration indefinitely.

Only HTTP 200 responses up to 4 MiB are accepted. An unchanged file skips
restart. A changed file must contain an inbound and pass `sing-box check`.
The updater saves a sibling `.previous` copy, replaces the file atomically
and restarts sing-box. If the new procd instance fails to start or its PID
changes during the startup check, the updater restores the previous file
and restarts the service. This checks process stability only. A running
configuration may still break DNS or routing. Keep independent router access.
