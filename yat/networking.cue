package yat

// NetworkManager-dispatcher.service (used by tlp-rdw) is left out on purpose: it is
// enabled but only runs on demand, and yat reports units that aren't active as drift
modules: networking: {
	packages: [
		"networkmanager",
		"network-manager-applet",
		"wpa_supplicant",
		"ufw",
		"net-tools",
		"nfs-utils",
	]
	units: [
		"NetworkManager.service",
		"ufw.service",
	]
}

modules: vpn: {
	packages: [
		"mullvad-vpn",
		"openvpn",
		"networkmanager-openvpn",
		"wireguard-tools",
	]
	aurPackages: [
		"netbird",
		"netbird-ui-bin",
		"mullvad-browser-bin",
	]
	units: [
		"mullvad-daemon.service",
		// the netbird client daemon, instance "main" (socket /var/run/netbird/main.sock)
		"netbird@main.service",
	]
}
