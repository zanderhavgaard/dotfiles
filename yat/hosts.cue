package yat

// The modules each machine has, keyed by hostname.
hosts: {
	// Framework Laptop 13 (AMD Ryzen AI 300)
	artemis: modules: [
		"base", "maintenance",
		"amd", "framework", "laptop", "keyboard",
		"networking", "vpn",
		"audio", "niri", "theming", "japaneseInput",
		"shell", "cliTools", "diagnostics",
		"helix", "neovim", "otherEditors",
		"development", "python", "containers", "kubernetes", "ai",
		"terminals", "browsers", "chat", "apps", "gaming", "androidFileTransfer",
		"media", "musicLibrary", "optical",
		"fonts", "nerdFonts",
	]

	// ThinkPad X250 (Intel Broadwell)
	phobos: modules: [
		"base", "maintenance",
		"intel", "laptop", "keyboard",
		"networking", "vpn",
		"audio", "niri", "theming", "japaneseInput",
		"shell", "cliTools", "diagnostics",
		"helix", "neovim",
		"development", "python", "ai",
		"terminals", "browsers", "chat", "apps",
		"media",
		"fonts", "nerdFonts",
	]
}
