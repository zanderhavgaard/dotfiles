pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// The power menu's state and actions: lock, sleep, log out, restart, shut
// down. The menu itself is power/PowerMenu.qml; the bar's POWER panel opens
// it, as does `qs ipc call power toggle` (or open / close).
Singleton {
    id: root

    property bool open: false

    readonly property string lockScript: Quickshell.env("HOME") + "/dotfiles/scripts/lock.sh"

    // key: the letter that triggers it in the menu; confirm: needs a second
    // activation (the session ends, unsaved work with it)
    readonly property var actions: [
        { id: "lock", label: "Lock", key: "L", glyph: "\u{f033e}", confirm: false },
        { id: "sleep", label: "Sleep", key: "S", glyph: "\u{f0904}", confirm: false },
        { id: "logout", label: "Log out", key: "E", glyph: "\u{f0343}", confirm: true },
        { id: "reboot", label: "Restart", key: "R", glyph: "\u{f0709}", confirm: true },
        { id: "poweroff", label: "Shut down", key: "P", glyph: "\u{f0425}", confirm: true },
    ]

    function run(id) {
        open = false;
        switch (id) {
        // lock.sh waits until niri confirms the lock (falling back to
        // swaylock), so sleep never suspends with the desktop showing, even
        // without swayidle; swayidle's own before-sleep lock is then a no-op.
        // Own scope: a swaylock fallback mustn't live in quickshell.service.
        case "lock":
            Status.runApp([lockScript], "lock");
            break;
        case "sleep":
            Status.runApp(["sh", "-c", lockScript + " && systemctl suspend"], "sleep");
            break;
        case "logout":
            Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]);
            break;
        case "reboot":
            Quickshell.execDetached(["systemctl", "reboot"]);
            break;
        case "poweroff":
            Quickshell.execDetached(["systemctl", "poweroff"]);
            break;
        }
    }

    IpcHandler {
        target: "power"
        function toggle(): void { root.open = !root.open; }
        // not show/hide: `qs ipc call <target> show` lists the target instead
        function open(): void { root.open = true; }
        function close(): void { root.open = false; }
    }
}
