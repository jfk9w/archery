# archery

Personal package repository for Arch Linux and OpenWrt.

## Netis NX31 firmware

Run `./scripts/build-netis-nx31` on x86_64 Linux with the OpenWrt ImageBuilder
prerequisites. The default output directory is `out/netis-nx31/`. It contains
the 25.12.6 sysupgrade image, package manifest and `SHA256SUMS`. The build
never connects to a router. It includes the public Archery APK key and feed,
AmneziaWG, the three sing-box packages below, LuCI and diagnostic tools.

The **Build Netis NX31 firmware** workflow runs on firmware changes on
`main` or by manual dispatch. It uploads those files as an artifact and
checks the downloaded files. Select **publish** in a manual run on `main`
to also create a GitHub release.
Installation is manual. Back up the current configuration off the router,
verify the checksum after copying the image to the router and run
`sysupgrade -T /tmp/<image>.itb` before upgrading. This checks compatibility
without flashing. Test VPN connectivity after reboot with local access available.

For an update, change the version in the script and refresh
[`firmware/netis-nx31/sha256sums`](firmware/netis-nx31/sha256sums).
Use the matching mediatek/filogic release of AmneziaWG. Refresh Archery
pins when the published APKs change. The official package feeds can change
within a release, so compare the generated manifest before deployment.

## OpenWrt 25.12

[`luci-app-sing-box`](packages/luci-app-sing-box/README.md) embeds the
Dashboard in HTTP LuCI with session and ACL checks. It also provides
service controls and logs with any provider of `sing-box`. The embedded
Dashboard requires sing-box 1.14 or later. Subscription settings appear
when `sing-box-autoconf` is installed.

[`sing-box-nano`](packages/sing-box-nano/README.md) provides sing-box for
ARM64 routers with the system TUN stack and Clash API. It replaces the
standard package. Check any existing configuration before switching.

[sing-box-autoconf](packages/sing-box-autoconf/README.md) updates the
sing-box configuration from an HTTPS subscription. The build workflow
signs the APK and index with a separate RSA key from the
`ARCHERY_APK_PRIVATE_KEY` Actions secret. The matching public key is
tracked in `keys/archery.pem`. Increment the APK revision in
`build.sh` for every package change.

On aarch64_cortex-a53 routers, verify the key digest against a trusted
copy before adding the feed. A trusted key can sign any package.

```sh
set -e
base=https://jfk9w.github.io/archery/openwrt
curl -fsS "$base/archery.pem" -o /tmp/archery.pem
echo 'be536b5157ea5b11b57a26fc7da139f81bda2c97bab333476b2cf1ccaa225829  /tmp/archery.pem' | sha256sum -c -
cp /tmp/archery.pem /etc/apk/keys/archery.pem
echo "$base/25.12/aarch64_cortex-a53/packages.adb" > /etc/apk/repositories.d/archery.list
apk update
apk add sing-box-autoconf
```



## Packages

### `amneziawg-linux-lts`

A prebuilt AmneziaWG kernel module for Arch Linux's `linux-lts` kernel. Each
package is built for one exact kernel package version and depends on that same
version of `linux-lts`. This prevents pacman from upgrading the kernel before a
matching module package has been published.

The package installs the compressed module under
`/usr/lib/modules/<kernel>/updates/archery` and provides `AMNEZIAWG-MODULE` and
`amneziawg-dkms`. It conflicts with the DKMS, Git DKMS and other prebuilt
AmneziaWG module variants, including the former `amneziawg-linux-lts-bin` name.
It contains only the kernel module; install `amneziawg-tools` separately for the
userspace commands and configuration helpers.

Its version has the form `<module-version>.<kernel-package-version>-1`, for
example `1.0.20260329.6.18.44.1-1`.

### `nvidia-open-lts-meta`

Version guard for Arch Linux's official `nvidia-open-lts` package. Before
updating its pins, the workflow downloads the signed official package and
checks that its `nvidia.ko.zst` is installed below the module directory of the
current `linux-lts` release. The meta-package then depends on the exact versions
of both `linux-lts` and `nvidia-open-lts`.

Its version explicitly includes the driver and kernel package versions, for
example `610.57.04.6.18.45.1-1`. If the official NVIDIA package temporarily
targets a different kernel, the existing pins remain published and prevent a
partial upgrade until Arch publishes a matching pair.

### `ffmpeg-cuda-full`

A binary build based on the AUR `ffmpeg-cuda-full` recipe, with CUDA/NVENC,
nonfree `libfdk-aac`, and the complete codec and hardware-acceleration set from
that recipe. It provides and conflicts with `ffmpeg`, so packages depending on
the regular FFmpeg package can use it as a replacement.

The build keeps Arch's portable x86_64 compiler flags instead of the AUR
recipe's host-specific `-march=native`. Its version records both upstream
FFmpeg and the complete CUDA package version, for example
`2:9.0.1.13.3.1.1-1` for FFmpeg 9.0.1 and CUDA 13.3.1-1. The exact CUDA version
is also a build dependency.

### `caddy`

A custom, statically linked Caddy binary built with `xcaddy`. It includes:

- Porkbun DNS support (`github.com/caddy-dns/porkbun`);
- Selectel DNS support (`github.com/jfk9w-go/caddy-dns-selectel`);
- layer 4 proxying (`github.com/mholt/caddy-l4`);
- response body replacement (`github.com/caddyserver/replace-response`).

The package has the same name as the official Arch package and the `archery`
repository is placed before the official repositories, so this build takes
precedence. Like the official package, it creates the `caddy` system user and
runtime/data directories, installs Caddyfile and API systemd units, provides a
default `/etc/caddy/Caddyfile` and serves a welcome page from
`/usr/share/caddy`. The default Caddyfile is tracked as a pacman backup file, so
local configuration is preserved across package upgrades. Shell completions are
installed for bash, fish and zsh. The `mailcap` dependency supplies the system
MIME type database used by Caddy's file server. Runtime state, including ACME
accounts, certificates and the autosaved configuration, is stored below
`/var/lib/caddy`.

Its version has the form `<caddy-version>.<package-change-timestamp>-1`. The UTC
timestamp comes from the latest commit that changed `packages/caddy` or its
preparation script. Consequently, changing a plugin produces an upgrade even
when the upstream Caddy version stays the same.

## Local build

Install `base-devel` and the current `linux-lts-headers`, then run:

```bash
./scripts/prepare-linux-lts packages/amneziawg-linux-lts/PKGBUILD
cd packages/amneziawg-linux-lts
makepkg --syncdeps --cleanbuild
```

For Caddy:

```bash
./scripts/prepare-caddy packages/caddy/PKGBUILD
cd packages/caddy
makepkg --syncdeps --cleanbuild
```

For the NVIDIA version guard, refresh the official databases, then run:

```bash
./scripts/prepare-nvidia-open-lts-meta packages/nvidia-open-lts-meta/PKGBUILD
cd packages/nvidia-open-lts-meta
makepkg --nodeps --cleanbuild
```

For FFmpeg with CUDA, install its runtime and build dependencies, then run:

```bash
./scripts/prepare-ffmpeg-cuda-full packages/ffmpeg-cuda-full/PKGBUILD
cd packages/ffmpeg-cuda-full
makepkg --syncdeps --cleanbuild
```

`prepare-linux-lts` pins both the pacman package version and the kernel release.
Consequently, pacman will refuse to upgrade `linux-lts` until a matching module
package is available.

`prepare-nvidia-open-lts-meta` verifies the module directory in Arch's signed
binary package before changing either exact dependency.

The scheduled Caddy update workflow follows the latest non-prerelease GitHub
release automatically. Patch updates are committed directly to `main` seven
days after publication, and minor updates after fourteen days. Major updates
open a pull request after thirty days and require a manual merge. Direct commits
dispatch the normal package build and publication workflow; merging a major
update pull request triggers it through the push to `main`.

## Publishing

The build workflow creates a signed pacman repository and deploys it through
GitHub Pages. Before running it:

1. Enable GitHub Pages with **GitHub Actions** as its source.
2. Create a dedicated, preferably unencrypted repository signing key.
3. Export the private key, encode it with `base64 --wrap=0`, and save it as the
   `ARCHERY_GPG_PRIVATE_KEY` Actions secret.

The public key and its fingerprint are published as `archery.gpg` and
`archery.fingerprint`.

Scheduled and push-triggered builds reuse a package already present in the
signed published database when its complete version is unchanged. Manual
workflow runs always rebuild every package. Set the `SMTP_URL`, `SMTP_USERNAME`,
`SMTP_PASSWORD`, `SMTP_FROM` and `SMTP_TO` Actions secrets to receive an email
after a successful deployment that contains newly built packages, then set the
`ENABLE_EMAIL_NOTIFICATIONS` repository variable to `true`. Notifications are
disabled when that variable is absent. `SMTP_URL` may use either
`smtp://host:587` with STARTTLS or `smtps://host:465`.

## Client setup

Download the repository key and inspect its fingerprint:

```bash
curl --fail --silent --show-error --location \
  https://jfk9w.github.io/archery/archery.gpg \
  --output /tmp/archery.gpg

gpg --show-keys --with-fingerprint /tmp/archery.gpg
```

Verify the displayed fingerprint against a trusted copy provided by the
repository owner. Then import the key into pacman's keyring and locally sign it:

```bash
sudo pacman-key --add /tmp/archery.gpg
sudo pacman-key --lsign-key FINGERPRINT
```

Add the repository before the official repositories in `/etc/pacman.conf`:

```ini
[archery]
SigLevel = Required DatabaseOptional
Server = https://jfk9w.github.io/archery/$arch
```

Refresh the databases and install the package in the same transaction, so the
kernel and its module cannot get out of sync:

```bash
sudo pacman -Syu amneziawg-linux-lts nvidia-open-lts-meta
```

Kernel-module tags are not automatically followed: their version number does
not reliably identify protocol compatibility with the separately released
userspace tools. Run the update workflow manually with an explicitly tested
version. It updates the pinned version and checksum and commits them to `main`;
that commit triggers a package build.
