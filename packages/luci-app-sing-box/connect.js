// Use the authenticated gateway, with no sing-box credential in browser storage.
localStorage.setItem('sing-box-dashboard.servers', JSON.stringify({
	servers: [{ id: 'luci', name: 'OpenWrt', url: location.origin + location.pathname, secret: '' }],
	activeId: 'luci'
}));
