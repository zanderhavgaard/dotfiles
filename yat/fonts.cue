package yat

modules: fonts: {
	packages: [
		"gnu-free-fonts",
		"noto-fonts",
		"noto-fonts-cjk",
		"noto-fonts-emoji",
		"noto-fonts-extra",
		"ttf-bitstream-vera",
		"ttf-caladea",
		"ttf-carlito",
		"ttf-dejavu",
		"ttf-droid",
		"ttf-ibm-plex",
		"ttf-liberation",
		"ttf-opensans",
		"ttf-ubuntu-font-family",
	]
	aurPackages: ["ttf-shippori-mincho"]
}

modules: nerdFonts: packages: [
	"ttf-hack-nerd",
	"ttf-martian-mono-nerd",
	"ttf-nerd-fonts-symbols",
]
