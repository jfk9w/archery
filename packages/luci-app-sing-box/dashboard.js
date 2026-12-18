'use strict';
'require view';

return view.extend({
	render: function() {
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
