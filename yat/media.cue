package yat

modules: media: {
	packages: [
		"fooyin",
		"mpv",
		"vlc",
		"vlc-plugins-all",
		"yt-dlp",
	]
	aurPackages: [
		"jellyfin-desktop",
		"music-assistant-desktop",
		"supersonic-desktop",
	]
}

// tagging and organising the music library
modules: musicLibrary: packages: [
	"beets",
	"chromaprint",
	"picard",
	"python-discogs-client",
	"python-pyacoustid",
	"python-pylast",
]

// optical drives and ripping, see:
// https://aur.archlinux.org/packages/makemkv?O=0
// https://cable.ayra.ch/makemkv/
modules: optical: {
	packages: [
		"aribb24",
		"cdparanoia",
		"dvd+rw-tools",
		"flac",
		"handbrake",
		"jre17-openjdk",
		"kodi",
		"libbluray",
		"libdvdcss",
		"libdvdnav",
		"lsscsi",
		"whipper",
	]
	aurPackages: [
		"makemkv",
		"makemkv-libaacs",
	]
}
