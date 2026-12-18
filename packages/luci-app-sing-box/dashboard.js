'use strict';
'require view';
'require rpc';

const status = rpc.declare({ object: 'luci.sing-box', method: 'status' });

return view.extend({
	load: function() { return status(); },
	render: function(s) {
		const version = /\b(\d+)\.(\d+)\./.exec(s.version);
		if (version && Number(version[1]) === 1 && Number(version[2]) < 14)
			return E('p', {}, _('Dashboard requires sing-box 1.14 or later. Settings and Logs are still available.'));
		if (!s.dashboard)
			return E('p', {}, _('Configure the sing-box API on 127.0.0.1:9090 with a secret in the active JSON file to use Dashboard.'));
		if (!s.running)
			return E('p', {}, _('Start sing-box in Settings to use Dashboard.'));
		if (location.protocol !== 'http:')
			return E('p', {}, _('Open LuCI over HTTP to use this HTTP-only dashboard.'));
		const url = 'http://' + location.hostname + ':9091/cgi-bin/luci/sing-box/';
		return E('div', {}, [
			E('div', { 'style': 'display:flex;align-items:center;justify-content:space-between;margin-bottom:1em' }, [
				E('h2', { 'style': 'margin:0' }, 'sing-box'),
				E('a', { 'class': 'btn', 'target': '_blank', 'rel': 'noopener', 'href': url }, _('Open in new tab'))
			]),
			E('iframe', { 'src': url, 'title': 'sing-box Dashboard',
				'style': 'display:block;width:100%;height:calc(100vh - 220px);min-height:500px;border:0',
				'referrerpolicy': 'no-referrer' })
		]);
	},
	handleSaveApply: null, handleSave: null, handleReset: null
});
