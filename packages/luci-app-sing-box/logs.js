'use strict';
'require view';
'require fs';
'require poll';

return view.extend({
	render: function() {
		const log = E('pre', { 'style': 'white-space:pre-wrap;overflow:auto;max-height:70vh' });
		const refresh = async () => {
			const res = await fs.exec('/usr/libexec/luci-sing-box', ['logs']);
			const bottom = log.scrollTop + log.clientHeight >= log.scrollHeight - 8;
			log.textContent = res.stdout || _('No log entries.');
			if (bottom) log.scrollTop = log.scrollHeight;
		};
		poll.add(refresh, 5);
		return E('div', {}, [E('h2', {}, _('sing-box logs')), log]);
	},
	handleSaveApply: null, handleSave: null, handleReset: null
});
