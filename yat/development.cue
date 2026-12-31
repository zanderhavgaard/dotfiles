package yat

modules: development: {
	packages: [
		"clang",
		"cue",
		"deno",
		"eslint",
		"lazygit",
		"luacheck",
		"markdownlint-cli2",
		"mise",
		"nodejs",
		"npm",
		"postgresql-libs",
		"prettier",
		"rust",
		"rust-analyzer",
		"shellcheck",
		"shfmt",
		"sqlfluff",
		"usage",
		"yamllint",
	]
	aurPackages: [
		"hadolint-bin",
		"nodejs-markdown-toc",
	]
}

modules: python: packages: [
	"python",
	"python-pip",
]

modules: containers: {
	packages: [
		"docker",
		"docker-buildx",
		"docker-compose",
		"lazydocker",
	]
	units: ["docker.service"]
}

modules: kubernetes: packages: [
	"cilium-cli",
	"cosign",
	"helm",
	"k9s",
	"kind",
	"kubectl",
	"kubectx",
	"kubeseal",
	"kustomize",
	"minikube",
	"talosctl",
]

modules: ai: aurPackages: [
	"claude-code",
	"mistral-vibe-bin",
	"mistral-vibe-desktop-bin",
]
