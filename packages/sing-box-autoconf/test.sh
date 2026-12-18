#!/bin/sh
# Run under OpenWrt ash with the update script as the first argument.
set -eu
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
sed -e "s|/var/run/sing-box-autoconf.lock|$d/lock|" \
    -e 's|/etc/init.d/sing-box restart|mock_restart|' \
    -e 's|kill -0 "$pid"|true|' "$1" >"$d/check"
cd "$d"
cat >mocks <<'EOF'
uci() {
	case "$3" in
		*.enabled) echo 1;;
		*.url) echo https://example.invalid/config;;
		*.conffile) echo "$PWD/live";;
	esac
}
logger() { echo "$3"; }
sleep() { :; }
curl() {
	cat >/dev/null
	cat response >"$download"
	echo "$code"
}
mock_restart() {
	echo restart >>events
	if grep -q fail live; then return 1; fi
	echo 123 >pid
}
EOF
sed -i '/^service_pid()/,/^}/c service_pid() { cat pid; }' check
cat mocks check >run
echo 1 >pid
echo old >live
export code=200
cp live response
sh run
test ! -e events
echo '<html>' >response
if sh run; then exit 1; fi
echo '{"inbounds":[{"type":"invalid"}]}' >response
if sh run; then exit 1; fi
test ! -e events
echo '{"inbounds":[{"type":"direct","tag":"fail","listen_port":1234}]}' >response
if sh run; then exit 1; fi
test "$(cat live)" = old
test "$(wc -l <events)" -eq 2
echo 1 >pid
sed -i 's/fail/ok/' response
code=404
if sh run; then exit 1; fi
code=200
sh run
cmp response live
test "$(cat live.previous)" = old
test "$(wc -l <events)" -eq 3
echo 'Smoke tests passed'
