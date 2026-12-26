pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick

// System state for the bars and their hover cards: audio, media, brightness,
// battery, power profile, network, VPN, kernel, pending updates, .pacnew
// files, Arch news, firmware updates, plus the UI toggles shared between bars
// (idle inhibitor, date language).
Singleton {
    id: root

    readonly property string scripts: Quickshell.env("HOME") + "/dotfiles/scripts"

    // Apps and terminals started from the shell get their own systemd scope
    // (app-quickshell-<name>-<random>.scope, as other launchers name them)
    // instead of staying in quickshell.service, where their memory counted as
    // the shell's and restarting quickshell (after every config edit) killed
    // them. Short-lived helpers (niri msg, brightnessctl) don't need this.
    function scoped(cmd, name, workingDirectory) {
        const id = String(name).split("/").pop().replace(/[^A-Za-z0-9:_.]/g, "_");
        const unit = "app-quickshell-" + id + "-" + Math.floor(Math.random() * 1e9).toString(36) + ".scope";
        // execDetached can't take a working directory from QML: env -C does it
        const cd = workingDirectory ? ["env", "-C", workingDirectory] : [];
        return ["systemd-run", "--user", "--scope", "--collect", "--quiet", "--slice=app.slice",
                "--unit=" + unit, "--"].concat(cd, cmd);
    }

    // start an app, detached, in its own scope
    function runApp(cmd, name, workingDirectory) {
        Quickshell.execDetached(scoped(cmd, name || cmd[0], workingDirectory));
    }

    // run a command in a terminal window
    function inTerminal(cmd) {
        runApp(["ghostty", "-e"].concat(cmd), "ghostty");
    }

    // ---- audio ------------------------------------------------------------
    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property bool audioReady: sink !== null && sink.audio !== null
    readonly property real volume: audioReady ? sink.audio.volume : 0
    readonly property bool muted: audioReady && sink.audio.muted

    readonly property PwNode source: Pipewire.defaultAudioSource
    readonly property bool micReady: source !== null && source.audio !== null
    readonly property real micVolume: micReady ? source.audio.volume : 0
    readonly property bool micMuted: micReady && source.audio.muted

    PwObjectTracker {
        objects: [root.sink, root.source]
    }

    // for the sink or the source; 5% per step
    function stepVolume(node, steps) {
        if (node && node.audio)
            node.audio.volume = Math.max(0, Math.min(1, node.audio.volume + steps * 0.05));
    }
    function toggleMuted(node) {
        if (node && node.audio) node.audio.muted = !node.audio.muted;
    }

    // ---- media ------------------------------------------------------------
    // the player to report on: whichever is playing, else the one that played
    // last (so pausing it doesn't swap in another app's track), else the first
    // (playerctld is a proxy that mirrors another player; skipped)
    readonly property MprisPlayer player: {
        const ps = Mpris.players.values.filter(p => !p.dbusName.includes("playerctld"));
        return ps.find(p => p.isPlaying)
            ?? (lastPlaying && ps.includes(lastPlaying) ? lastPlaying : null)
            ?? ps[0] ?? null;
    }
    // nulls itself when that player goes away
    property MprisPlayer lastPlaying: null

    Instantiator {
        model: Mpris.players
        delegate: Connections {
            required property MprisPlayer modelData
            target: modelData
            function onIsPlayingChanged() {
                if (modelData.isPlaying) root.lastPlaying = modelData;
            }
            Component.onCompleted: if (modelData.isPlaying) root.lastPlaying = modelData
        }
    }

    // ---- screen brightness ----------------------------------------------
    // Read straight from sysfs (no process per poll). sysfs has no change
    // notification we can watch, so it's polled, and refreshed right away
    // when niri's brightness keys call `qs ipc call osd brightness`.
    property int brightness: -1   // percent, -1 until first read / no backlight
    property string backlight: "" // e.g. /sys/class/backlight/amdgpu_bl1

    Process {
        running: true
        command: ["sh", "-c", "ls -d /sys/class/backlight/* | head -n1"]
        stdout: StdioCollector {
            onStreamFinished: root.backlight = text.trim()
        }
    }

    FileView {
        id: maxBrightnessFile
        path: root.backlight !== "" ? root.backlight + "/max_brightness" : ""
        onLoaded: root.updateBrightness()
    }
    FileView {
        id: brightnessFile
        path: root.backlight !== "" ? root.backlight + "/brightness" : ""
        onLoaded: root.updateBrightness()
    }

    function updateBrightness() {
        const max = parseInt(maxBrightnessFile.text());
        const cur = parseInt(brightnessFile.text());
        if (max > 0 && !isNaN(cur)) brightness = Math.round(100 * cur / max);
    }

    function refreshBrightness() {
        if (backlight !== "") brightnessFile.reload();
    }

    function stepBrightness(steps) {
        Quickshell.execDetached(["brightnessctl", "--class=backlight", "set",
            Math.abs(steps * 5) + "%" + (steps > 0 ? "+" : "-")]);
        brightnessRecheck.restart();
    }

    Timer {
        id: brightnessRecheck
        interval: 100
        onTriggered: root.refreshBrightness()
    }

    // ---- battery ----------------------------------------------------------
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery !== null && battery.isLaptopBattery
    readonly property int batteryPercent: hasBattery && battery.energyCapacity > 0
        ? Math.round(100 * battery.energy / battery.energyCapacity) : 0
    readonly property bool charging: hasBattery
        && (battery.state === UPowerDeviceState.Charging || battery.state === UPowerDeviceState.FullyCharged
            || battery.state === UPowerDeviceState.PendingCharge)

    // ---- power profile (TLP sets the ACPI platform profile) --------------
    readonly property string powerProfile: profileFile.text().trim()

    FileView {
        id: profileFile
        path: "/sys/firmware/acpi/platform_profile"
        printErrors: false   // absent on desktops; reloaded every 5s
    }

    // brightness and profile: sysfs reads only, no processes
    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: {
            profileFile.reload();
            root.refreshBrightness();
        }
    }

    // ---- UI toggles ---------------------------------------------------------
    // the IdleInhibitor lives on the primary bar; deliberately not remembered,
    // so a restart can't leave the screen kept awake
    property bool idleInhibited: false

    // English/Japanese for the clock's date and the workspace numerals; click
    // the clock to switch. Remembered in ~/.local/state/quickshell/.../ui.json
    property alias japaneseDate: ui.japaneseDate

    FileView {
        path: Quickshell.statePath("ui.json")
        blockLoading: true
        printErrors: false   // missing on first run
        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: ui
            property bool japaneseDate: false
        }
    }

    // ---- network ----------------------------------------------------------
    property string network: ""       // connection name, "" when offline
    property string netDevice: ""     // e.g. wlan0, "" when offline

    // `nmcli monitor` prints a line on every NetworkManager change; re-read
    // the state (and the VPNs, whose tunnels show up there too) when it does,
    // instead of polling. It's restarted if it exits.
    Process {
        id: netMonitor
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: netRecheck.restart()
        }
        onExited: netMonitorRestart.restart()
    }

    Timer {
        id: netMonitorRestart
        interval: 5000
        onTriggered: netMonitor.running = true
    }

    // changes come in bursts: settle first
    Timer {
        id: netRecheck
        interval: 500
        onTriggered: {
            netProc.running = true;
            vpnProc.running = true;
        }
    }

    Process {
        id: netProc
        command: ["nmcli", "-t", "-f", "TYPE,STATE,DEVICE,CONNECTION", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                let name = "", dev = "";
                for (const line of text.split("\n")) {
                    // CONNECTION may itself contain ':' (escaped as '\:')
                    const [type, state, device, ...rest] = line.split(":");
                    if ((type === "wifi" || type === "ethernet") && state === "connected") {
                        name = rest.join(":").replace(/\\:/g, ":");
                        dev = device;
                        break;
                    }
                }
                root.network = name;
                root.netDevice = dev;
            }
        }
    }

    // network and VPN mostly come from `nmcli monitor`; this catches what it
    // misses (a VPN daemon reconnecting on its own)
    Timer {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            vpnProc.running = true;
            netProc.running = true;
        }
    }

    // ---- vpn: NetBird + Mullvad --------------------------------------------
    // Raw status JSON from both CLIs ({} when a daemon isn't running); the bar
    // and VpnCard derive everything from these.
    property var netbird: ({})
    property var mullvad: ({})

    // connected | connecting | disconnecting | off | (netbird's daemon status)
    readonly property string netbirdState: !netbird.management ? "off"
        : netbird.management.connected ? "connected"
        : String(netbird.daemonStatus || "off").toLowerCase()
    readonly property string mullvadState: mullvad.state || "off"

    function busy(state) {
        return state === "connecting" || state === "disconnecting";
    }

    // overall: connected | connecting | disconnected
    readonly property string vpnState: netbirdState === "connected" || mullvadState === "connected" ? "connected"
        : busy(netbirdState) || busy(mullvadState) ? "connecting"
        : "disconnected"
    // netbird | mullvad | netbird+mullvad | off
    readonly property string vpnLabel: {
        const on = [];
        if (netbirdState === "connected" || busy(netbirdState)) on.push("netbird");
        if (mullvadState === "connected" || busy(mullvadState)) on.push("mullvad");
        return on.length ? on.join("+") : "off";
    }

    function refreshVpn() {
        vpnProc.running = true;
    }

    Process {
        id: vpnProc
        command: ["sh", "-c",
            // (echo: the JSON has no trailing newline)
            "netbird status --json 2>/dev/null || echo '{}'; echo; echo ---; mullvad status -j 2>/dev/null || echo '{}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [nb, mv] = text.split("\n---");
                try { root.netbird = JSON.parse(nb); } catch (e) { root.netbird = {}; }
                try { root.mullvad = JSON.parse(mv); } catch (e) { root.mullvad = {}; }
            }
        }
    }

    // the script works out up/down (shared with the old waybar module)
    function toggleVpn(which) {
        Quickshell.execDetached([scripts + "/vpn-status.sh", "toggle-" + which]);
        vpnRecheck.restart();
    }

    Timer {
        id: vpnRecheck
        interval: 1500
        onTriggered: vpnProc.running = true
    }

    // ---- kernel -----------------------------------------------------------
    // kernelStale: the running kernel's modules are gone, i.e. linux was
    // upgraded and a reboot is pending.
    readonly property string kernel: osrelease.text().trim()
    property bool kernelStale: false

    FileView {
        id: osrelease
        path: "/proc/sys/kernel/osrelease"
        blockLoading: true
    }

    Process {
        id: staleProc
        command: ["test", "-d", "/usr/lib/modules/" + root.kernel]
        onExited: code => root.kernelStale = code !== 0
    }

    // ---- pending updates --------------------------------------------------
    property var updateList: []   // [{ name, from, to }]
    readonly property int updates: updateList.length

    Process {
        id: updatesProc
        // repo: checkupdates syncs a private copy of the db, never touches the real one
        // aur:  paru -Qua queries the AUR RPC for installed foreign packages
        command: ["sh", "-c", "checkupdates; paru -Qua"]
        stdout: StdioCollector {
            // both print "linux 7.2.14.arch1-1 -> 7.2.15.arch1-1"
            onStreamFinished: root.updateList = text.split("\n")
                .map(l => l.trim().split(/\s+/))
                .filter(f => f.length >= 4)
                .map(f => ({ name: f[0], from: f[1], to: f[3] }))
        }
    }

    // opens paru in a terminal; recount once the window closes (an upgrade
    // can leave a reboot, .pacnew files and read news behind)
    Process {
        id: paruProc
        // scoped like any app: a paru/makepkg build can take gigabytes
        command: root.scoped(["ghostty", "-e", "paru"], "paru")
        onExited: root.recheckLocal()
    }

    function runUpdates() {
        paruProc.running = true;
    }

    // the cheap, local checks
    function recheckLocal() {
        updatesProc.running = true;
        staleProc.running = true;
        pacnewProc.running = true;
        lastUpgradeProc.running = true;
    }

    Timer {
        interval: 10 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.recheckLocal()
    }

    // the network and fwupd ones, hourly
    Timer {
        interval: 60 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            newsProc.running = true;
            firmwareProc.running = true;
        }
    }

    // ---- .pacnew / .pacsave files -----------------------------------------
    // config files where a package shipped a new default that isn't merged
    property var pacnewList: []   // ["/etc/fstab.pacnew", ...]

    Process {
        id: pacnewProc
        // pacman db mode: only the active config files, no filesystem walk
        command: ["pacdiff", "--output", "--nocolor"]
        stdout: StdioCollector {
            onStreamFinished: root.pacnewList = text.split("\n").filter(l => l.trim() !== "")
        }
    }

    // pacdiff in a terminal, sudo for the merges; recount once it closes.
    // DIFFPROG is set here: the service's environment doesn't have fish's EDITOR.
    Process {
        id: pacdiffProc
        command: root.scoped(["ghostty", "-e", "env", "DIFFPROG=nvim -d", "pacdiff", "--sudo"], "pacdiff")
        onExited: pacnewProc.running = true
    }

    function runPacdiff() {
        pacdiffProc.running = true;
    }

    // ---- Arch news --------------------------------------------------------
    // news posted since the last full upgrade (what paru -Pw calls new):
    // read it before upgrading, it's where manual interventions are announced
    property var newsFeed: []     // [{ title, link, date }], newest first
    property real lastUpgrade: 0  // ms, the last "starting full system upgrade"
    readonly property var newsList: lastUpgrade > 0 ? newsFeed.filter(n => n.date > lastUpgrade) : []

    Process {
        id: lastUpgradeProc
        command: ["sh", "-c", "grep -F 'starting full system upgrade' /var/log/pacman.log | tail -n 1"]
        stdout: StdioCollector {
            // [2026-12-20T11:51:16+0100] [PACMAN] starting full system upgrade
            onStreamFinished: {
                const m = text.match(/^\[([^\]]+)([+-]\d\d)(\d\d)\]/);
                if (m) root.lastUpgrade = Date.parse(m[1] + m[2] + ":" + m[3]);
            }
        }
    }

    Process {
        id: newsProc
        command: ["curl", "--fail", "--silent", "--max-time", "20", "https://archlinux.org/feeds/news/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const items = text.match(/<item>[\s\S]*?<\/item>/g);
                if (!items) return;   // offline or a bad response: keep the last feed
                root.newsFeed = items.map(item => ({
                    title: root.unescapeXml((item.match(/<title>([\s\S]*?)<\/title>/) || [])[1] || ""),
                    link: (item.match(/<link>([\s\S]*?)<\/link>/) || [])[1] || "https://archlinux.org/news/",
                    date: root.parseRfc822((item.match(/<pubDate>([\s\S]*?)<\/pubDate>/) || [])[1] || "")
                }));
            }
        }
        // at login the network may not be up yet: try again in a minute
        onExited: code => { if (code !== 0) newsRetry.restart(); }
    }

    Timer {
        id: newsRetry
        interval: 60 * 1000
        onTriggered: newsProc.running = true
    }

    function unescapeXml(s) {
        return s.replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"")
            .replace(/&#39;/g, "'").replace(/&amp;/g, "&").trim();
    }

    // "Tue, 08 Dec 2026 15:42:33 +0000" -> ms (Date.parse only promises ISO)
    function parseRfc822(s) {
        const m = s.match(/(\d{1,2}) (\w{3}) (\d{4}) (\d\d:\d\d:\d\d) ([+-]\d\d)(\d\d)/);
        if (!m) return 0;
        const month = "JanFebMarAprMayJunJulAugSepOctNovDec".indexOf(m[2]) / 3 + 1;
        const pad = n => String(n).padStart(2, "0");
        return Date.parse(m[3] + "-" + pad(month) + "-" + pad(m[1]) + "T" + m[4] + m[5] + ":" + m[6]);
    }

    // one item: that post; more: the news page
    function openNews() {
        runApp(["xdg-open", newsList.length === 1 ? newsList[0].link : "https://archlinux.org/news/"]);
    }

    // ---- firmware updates -------------------------------------------------
    // from fwupd (LVFS); the metadata is refreshed by fwupd-refresh.timer
    property var firmwareList: []   // [{ name, from, to, urgent }]

    Process {
        id: firmwareProc
        // --json disables every prompt; the checks would only add prompts
        command: ["fwupdmgr", "get-updates", "--json", "--no-unreported-check", "--no-metadata-check"]
        stdout: StdioCollector {
            onStreamFinished: {
                let devices;
                try { devices = JSON.parse(text).Devices || []; } catch (e) { return; }
                root.firmwareList = devices.filter(d => (d.Releases || []).length > 0).map(d => {
                    const r = d.Releases[0];   // the newest
                    return {
                        name: d.Name || "device",
                        from: d.Version || "?",
                        to: r.Version || "?",
                        // LVFS lists the CVEs a release fixes in Issues
                        urgent: (r.Issues || []).length > 0 || r.Urgency === "high" || r.Urgency === "critical"
                    };
                });
            }
        }
    }

    // fwupdmgr update in a terminal (it asks polkit and offers the reboot)
    Process {
        id: fwupdProc
        command: root.scoped(["ghostty", "-e", "fwupdmgr", "update"], "fwupdmgr")
        onExited: firmwareProc.running = true
    }

    function runFirmwareUpdate() {
        fwupdProc.running = true;
    }
}
