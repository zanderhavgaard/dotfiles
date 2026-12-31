package yat

modules: terminals: packages: [
	"ghostty",
	"alacritty",
	"kitty",
	"wezterm",
]

modules: browsers: {
	packages: [
		"firefox",
		"chromium",
	]
	aurPackages: ["ladybird-bin"]
}

modules: chat: {
	packages: [
		"discord",
		"element-desktop",
		"nheko",
		"signal-desktop",
		"thunderbird",
	]
	aurPackages: ["slack-desktop"]
}

modules: apps: packages: [
	"bitwarden",
	"filezilla",
	"gnome-disk-utility",
	"guvcview",
	"imagemagick",
	"imv",
	"nextcloud-client",
	"obsidian",
	"rpi-imager",
	"thunar",
	"zathura",
	"zathura-pdf-mupdf",
	"zbar",
]

modules: gaming: packages: ["steam"]

modules: androidFileTransfer: packages: [
	"android-file-transfer",
	"gvfs-mtp",
	"libmtp",
]
