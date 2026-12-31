package yat

// helix, and the language servers, linters and formatters it uses
modules: helix: {
	packages: [
		"helix",
		"bash-language-server",
		"delve",
		"dockerfile-language-server",
		"gopls",
		"just-lsp",
		"kdlfmt",
		"markdown-oxide",
		"marksman",
		"prettier",
		"pyright",
		"ruff",
		"shellcheck",
		"shfmt",
		"taplo-cli",
		"tflint",
		"ty",
		"yaml-language-server",
		"yamlfmt",
		"yamllint",
	]
	aurPackages: [
		"golangci-lint-langserver-bin",
		"helm-ls-bin",
		"tofu-ls-bin",
		"vscode-langservers-extracted",
	]
}

modules: neovim: packages: [
	"neovim",
	"neovide",
	"ctags",
	"lua51",
	"luarocks",
	"python-msgpack",
	"python-pynvim",
	"stylua",
	"tree-sitter",
	"tree-sitter-cli",
	// the rest of the tree-sitter-grammars group comes with neovim
	"tree-sitter-bash",
	"tree-sitter-javascript",
	"tree-sitter-python",
	"tree-sitter-rust",
]

modules: otherEditors: packages: [
	"emacs",
	"zed",
]
