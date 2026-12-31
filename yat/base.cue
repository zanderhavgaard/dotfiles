package yat

// what the installer puts on every machine, see part2_arch_installer.sh in alac
modules: base: {
	packages: [
		"base",
		"base-devel",
		"linux",
		"linux-headers",
		"linux-lts",
		"linux-lts-headers",
		"linux-firmware",
		"lvm2",
		"grub",
		"efibootmgr",
		"os-prober",
		"dosfstools",
		"mtools",
		"man-db",
		"git",
		"vim",
		"less",
		"wget",
		"openssh",
		"inetutils",
		"usbutils",
		"ly",
	]
	units: [
		"systemd-timesyncd.service",
		"fstrim.timer",
		"ly@tty2.service",
	]
	userUnits: ["ssh-agent.socket"]
}

// keeping pacman, the AUR and firmware up to date
modules: maintenance: {
	packages: [
		"pacman-contrib",
		"reflector",
		"devtools",
		"fwupd",
	]
	aurPackages: ["paru"]
	units: [
		"paccache.timer",
		"reflector.timer",
		"fwupd-refresh.timer",
	]
}
