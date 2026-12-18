'use strict';
import { cursor } from 'uci';
import { init_enabled } from 'luci.sys';
import { access, popen, readfile } from 'fs';
import { connect } from 'ubus';

const name = 'sing-box-autoconf';

function hasUpdater() {
	// UCI may retain the subscription (including its secret) after uninstall.
	return !!(access('/usr/libexec/sing-box-autoconf', 'x') &&
		access('/etc/init.d/sing-box-autoconf', 'x'));
}

function dashboardConfigured(c) {
	try {
		const path = c.get('sing-box', 'main', 'conffile');
		const config = json(readfile(path));
		for (let s in config.services)
			if (s.type == 'api' && s.listen == '127.0.0.1' &&
			    s.listen_port == 9090 && s.secret) return true;
	} catch (e) {
		return false;
	}
	return false;
}

function running(bus, service) {
	const list = bus.call('service', 'list', { name: service });
	for (let k, v in list?.[service]?.instances)
		if (v.running) return true;
	return false;
}

return {
	'luci.sing-box': {
		status: {
			call: function() {
				const c = cursor();
				const bus = connect();
				const f = popen('/usr/bin/sing-box version 2>/dev/null');
				const version = f ? trim(f.read('line') || '') : '';
				if (f) f.close();
				const info = {
					version,
					running: running(bus, 'sing-box'),
					boot: init_enabled('sing-box') && c.get('sing-box', 'main', 'enabled') != '0',
					dashboard: dashboardConfigured(c),
					autoconf: hasUpdater()
				};
				if (info.autoconf) {
					info.polling = running(bus, name);
					info.enabled = c.get(name, 'main', 'enabled') == '1';
					info.interval = +c.get(name, 'main', 'interval') || 3600;
				}
				return info;
			}
		},
		// The URL contains a credential. Only the write ACL grants this method.
		subscription: {
			call: function() {
				if (!hasUpdater()) return { ok: false };
				return { url: cursor().get(name, 'main', 'url') || '' };
			}
		},
		configure: {
			args: { url: '', enabled: false, interval: 0 },
			call: function(req) {
				if (!hasUpdater()) return { ok: false };
				const c = cursor();
				const a = req.args;
				if (a.interval < 60 || a.interval > 604800 ||
				    (a.url && (!match(a.url, /^https:\/\/[^\s"\\]+$/) || length(a.url) > 2048)) ||
				    (a.enabled && !a.url && !c.get(name, 'main', 'url')))
					return { ok: false };
				if (a.url && !c.set(name, 'main', 'url', a.url)) return { ok: false };
				return { ok: c.set(name, 'main', 'enabled', a.enabled ? '1' : '0') &&
					c.set(name, 'main', 'interval', '' + a.interval) && c.commit(name) };
			}
		}
	}
};
