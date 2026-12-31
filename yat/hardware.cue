package yat

modules: amd: packages: [
	"amd-ucode",
	"mesa",
	"vulkan-radeon",
]

// Intel graphics from Broadwell on; intel-media-driver is for hardware video decoding
modules: intel: packages: [
	"intel-ucode",
	"mesa",
	"vulkan-intel",
	"intel-media-driver",
]

modules: framework: packages: ["framework-system"]

// see: https://wiki.archlinux.org/title/TLP
//
// TODO: tlp also needs systemd-rfkill masked, which yat can't declare yet. Move this to a
// shell hook once yat has them, until then run it by hand:
//   sudo systemctl mask systemd-rfkill.service systemd-rfkill.socket
modules: laptop: {
	packages: [
		"tlp",
		"tlp-rdw",
		"ethtool",
		"smartmontools",
		"brightnessctl",
		"bolt", // thunderbolt/usb4
	]
	units: ["tlp.service"]
}

modules: keyboard: {
	packages: [
		"keyd",
		"libinput-tools",
		"wev",
	]
	units: ["keyd.service"]
}
