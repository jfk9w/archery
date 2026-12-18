'use strict';
'require view';
'require rpc';
'require fs';
'require ui';

const status = rpc.declare({ object: 'luci.sing-box', method: 'status' });
const configure = rpc.declare({ object: 'luci.sing-box', method: 'configure',
	params: ['url', 'enabled', 'interval'] });

return view.extend({
	load: function() { return status(); },
	render: function(s) {
		const url = E('input', { type: 'password', autocomplete: 'new-password',
			placeholder: s.configured ? _('Leave blank to keep current URL') : 'https://…' });
		const interval = E('input', { type: 'number', min: 60, max: 604800, value: s.interval });
		const enabled = E('input', { type: 'checkbox' });
		enabled.checked = s.enabled;
		const row = (title, field) => E('div', { 'class': 'cbi-value' }, [
			E('label', { 'class': 'cbi-value-title' }, title),
			E('div', { 'class': 'cbi-value-field' }, [field])
		]);
		const button = (text, action) => E('button', { 'class': 'btn cbi-button-action', type: 'button',
			click: ui.createHandlerFn(this, async () => {
				if (action === 'reload') {
					if (!interval.value || !interval.checkValidity()) throw new Error(_('Choose 60 to 604800 seconds.'));
					const result = await configure(url.value.trim(), enabled.checked, Number(interval.value));
					if (!result.ok) throw new Error(_('Check the HTTPS subscription URL and interval.'));
					url.value = '';
				}
				const result = await fs.exec('/usr/libexec/luci-sing-box', [action]);
				if (result.code !== 0) throw new Error(_('Action failed. See Logs.'));
				if (action === 'stop' || action === 'start' || action === 'restart')
					await new Promise(resolve => setTimeout(resolve, 1500));
				location.reload();
			})
		}, text);
		return E('div', {}, [
			E('h2', {}, s.version || 'sing-box'),
			E('div', { 'class': 'cbi-section' }, [
				row(_('Service'), E('span', {}, s.running ? _('Running') : _('Stopped'))),
				row(_('Actions'), E('div', {}, [
					button(s.running ? _('Stop') : _('Start'), s.running ? 'stop' : 'start'), ' ',
					button(_('Restart'), 'restart')
				])),
				row(_('Start on boot'), button(s.boot ? _('Disable') : _('Enable'), s.boot ? 'disable' : 'enable'))
			]),
			E('div', { 'class': 'cbi-section' }, [
				E('h3', {}, _('Configuration subscription')),
				row(_('Updater'), E('span', {}, s.polling ? _('Running') : _('Stopped'))),
				row(_('Automatic updates'), enabled),
				row(_('HTTPS URL'), url),
				row(_('Interval (seconds)'), interval),
				row('', E('div', {}, [button(_('Save and apply'), 'reload'), ' ', button(_('Update now'), 'update')]))
			])
		]);
	},
	handleSaveApply: null, handleSave: null, handleReset: null
});
