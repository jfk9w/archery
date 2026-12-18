'use strict';
import { stdin } from 'fs';
import { connect } from 'ubus';
const bus = connect();
const sid = stdin.read('all');
// Looking up a SID directly resets rpcd's idle timer. Background stream
// checks must let an idle session expire normally.
if (ARGV[0] == 'stream') {
	for (let s in bus.call('session', 'list', {}, 'multiple')) {
		if (s.ubus_rpc_session != sid) continue;
		const rights = s.acls?.['access-group']?.['luci-app-sing-box'];
		exit(s.data?.username && s.data?.token && index(rights || [], 'write') >= 0 ? 0 : 1);
	}
	exit(1);
}
const session = bus.call('session', 'get', { ubus_rpc_session: sid, keys: ['token', 'username'] });
if (!session?.values?.username || !session?.values?.token)
	exit(1);
const grant = bus.call('session', 'access', {
	ubus_rpc_session: sid, scope: 'access-group', object: 'luci-app-sing-box', function: 'write'
});
exit(grant?.access ? 0 : 1);
