package yat

modules: shell: packages: [
	"bash",
	"bash-completion",
	"fish",
	"fisher",
	"zsh",
	"zsh-completions",
	"starship",
	"zellij",
	"direnv",
	"zoxide",
	"fzf",
	"grc",
]

modules: cliTools: {
	packages: [
		"7zip",
		"ast-grep",
		"bat",
		"broot",
		"duf",
		"dust",
		"eza",
		"fd",
		"gdu",
		"git-delta",
		"github-cli",
		"glow",
		"go-task",
		"go-yq",
		"gum",
		"handlr-regex",
		"hub",
		"jq",
		"just",
		"magic-wormhole",
		"moreutils",
		"ncdu",
		"pandoc-cli",
		"prettyping",
		"pwgen",
		"ranger",
		"ripgrep",
		"sad",
		"tealdeer",
		"the_silver_searcher",
		"tokei",
		"tree",
		"unarchiver",
		"unzip",
		"yazi",
		"zip",
		// previews in yazi and ranger
		"ffmpegthumbnailer",
		"poppler",
		// text mode browsers
		"lynx",
		"w3m",
		// important
		"cowsay",
		"fastfetch",
		"figlet",
		"fortune-mod",
		"lolcat",
		"pfetch-rs",
	]
	aurPackages: [
		"cbonsai",
		"cli-visualizer",
	]
}

// looking at what the machine and the network are doing
modules: diagnostics: packages: [
	"arp-scan",
	"bind",
	"bottom",
	"btop",
	"doggo",
	"htop",
	"ipmitool",
	"nload",
	"nmap",
	"picocom",
	"procs",
	"sysstat",
	"tcpdump",
	"whois",
]
