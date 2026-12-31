package yat

modules: audio: {
	packages: [
		"alsa-lib",
		"alsa-plugins",
		"alsa-utils",
		"pipewire",
		"pipewire-alsa",
		"pipewire-jack",
		"pipewire-pulse",
		"wireplumber",
		"pamixer",
		"pavucontrol",
		"playerctl",
	]
	aurPackages: ["pwvucontrol"]
	userUnits: [
		"pipewire.socket",
		"pipewire-pulse.socket",
		"wireplumber.service",
	]
}

// the niri session. The user units come from systemd/user in this repo, and
// scripts/niri-setup-systemd-units.sh hooks them up to niri.service
modules: niri: {
	packages: [
		"niri",
		"xwayland-satellite",
		"xdg-desktop-portal",
		"xdg-desktop-portal-gnome",
		"xdg-desktop-portal-gtk",
		"xdg-desktop-portal-wlr",
		"qt5-wayland",
		"qt6-wayland",
		"kanshi",
		"wdisplays",
		"awww",
		"swayidle",
		"swaylock",
		"fuzzel",
		"grim",
		"slurp",
		"wf-recorder",
		"wl-clipboard",
		"gnome-keyring",
		"libsecret",
		"seahorse",
	]
	aurPackages: ["quickshell-git"]
	userUnits: [
		"quickshell.service",
		"kanshi.service",
		"awww.service",
		"awww-cycle.timer",
		"swayidle.service",
		"gnome-keyring-daemon.socket",
	]
}

modules: theming: {
	packages: [
		"adw-gtk-theme",
		"adwaita-icon-theme",
		"breeze-icons",
		"capitaine-cursors",
		"materia-gtk-theme",
		"papirus-icon-theme",
		"kvantum",
		"kvantum-qt5",
		"nwg-look",
		"qt5ct",
		"qt6ct",
	]
	aurPackages: [
		"arc-gtk-theme",
		"catppuccin-cursors-mocha",
		"catppuccin-gtk-theme-mocha",
		"colloid-cursors-git",
		"colloid-gtk-theme-git",
		"colloid-icon-theme-git",
		"kvantum-theme-catppuccin-git",
		"plasma6-themes-colloid-git",
	]
}

// the four fcitx5 packages are the fcitx5-im group
modules: japaneseInput: packages: [
	"fcitx5",
	"fcitx5-configtool",
	"fcitx5-gtk",
	"fcitx5-qt",
	"fcitx5-mozc",
]
