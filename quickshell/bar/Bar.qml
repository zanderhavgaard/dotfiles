import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

// A bar along the top edge, one flat colour, split into segments
// (Tile.qml, Module.qml) by 1px seams: docked (full width, flush, a 1px rule
// below instead of a shadow) or floating, set by Theme.barGap.
//   workspaces │ column map │ kernel │ updates ...... media │ status │ tray │ date time
PanelWindow {
    id: bar

    required property ShellScreen modelData

    readonly property string output: modelData.name
    // window-bound things (the idle inhibitor) live on one bar only
    readonly property bool primary: modelData === Quickshell.screens[0]

    screen: modelData
    anchors {
        top: true
        left: true
        right: true
    }
    // the bar plus any gap above it; floating, the window reaches
    // Theme.shadowPad further for the shadow, which is outside the input mask
    exclusiveZone: Theme.barGap + Theme.barSize
    implicitHeight: Theme.barGap + Theme.barSize + (Theme.barDocked ? 0 : Theme.shadowPad)
    color: "transparent"
    mask: Region { item: card }
    WlrLayershell.namespace: "qs-bar"

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // compositor only honours this while the bar is visible, which it always is
    IdleInhibitor {
        window: bar
        enabled: bar.primary && Status.idleInhibited
    }

    Card {
        id: card
        x: Theme.barGap
        y: Theme.barGap
        width: bar.width - 2 * Theme.barGap
        height: Theme.barSize
        shadow: !Theme.barDocked

        // docked: a rule along the bottom edge instead of the shadow
        Rectangle {
            visible: Theme.barDocked
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 1
            color: Theme.gutter
        }

        // ---- left: workspaces, column map, kernel, updates ---------------
        RowLayout {
            anchors {
                left: parent.left
                top: parent.top
            }
            spacing: Theme.tileGap

            Tile {
                pad: 0
                seamRight: true
                Workspaces { output: bar.output }
            }

            Tile {
                seamRight: true
                // only while the active workspace has columns
                visible: columnMap.columns.length > 0
                ColumnMap {
                    id: columnMap
                    output: bar.output
                    outputWidth: bar.screen.width
                }
            }

            // "reboot" in yellow once linux was upgraded under the running kernel
            Module {
                seamRight: true
                icon: Theme.glyph.linux
                iconColor: Status.kernelStale ? Theme.yellow : Theme.subtext
                text: Status.kernelStale ? "reboot" : Status.kernel
                textColor: Status.kernelStale ? Theme.yellow : Theme.subtext
                cursorShape: Qt.ArrowCursor
            }

            // hover: the package list; click: paru
            Module {
                id: updates
                seamRight: true
                visible: Status.updates > 0
                icon: Theme.glyph.updates
                iconColor: Theme.orange
                text: Status.updates
                onLeftClicked: Status.runUpdates()

                UpdatesCard { anchorItem: updates }
            }
        }

        // ---- right: media, status, tray, clock ---------------------------------
        RowLayout {
            anchors {
                right: parent.right
                top: parent.top
            }
            spacing: Theme.tileGap

            Tile {
                seamLeft: true
                pad: 6
                visible: mediaRing.player !== null
                MediaRing { id: mediaRing }
            }

            // click: mute toggle, scroll: level. A live mic is yellow so it's noticed.
            Module {
                id: mic
                seamLeft: true
                icon: Status.micMuted ? Theme.glyph.micOff : Theme.glyph.mic
                iconColor: Status.micMuted ? Theme.subtext : Theme.yellow
                text: Status.micMuted ? "" : Math.round(Status.micVolume * 100)
                onLeftClicked: Status.toggleMuted(Status.source)
                onRightClicked: Quickshell.execDetached(["pwvucontrol"])
                onScrolled: steps => Status.stepVolume(Status.source, steps)

                AudioCard {
                    anchorItem: mic
                    node: Status.source
                    input: true
                }
            }

            Module {
                id: vol
                seamLeft: true
                icon: Status.muted ? Theme.glyph.volumeOff
                    : Theme.glyph.volume[Math.min(2, Math.floor(Status.volume * 3))]
                iconColor: Status.muted ? Theme.subtext : Theme.fgDark
                text: Status.muted ? "" : Math.round(Status.volume * 100)
                onLeftClicked: Quickshell.execDetached(["pwvucontrol"])
                onRightClicked: Status.toggleMuted(Status.sink)
                onScrolled: steps => Status.stepVolume(Status.sink, steps)

                AudioCard {
                    anchorItem: vol
                    node: Status.sink
                }
            }

            Module {
                seamLeft: true
                visible: Status.brightness >= 0
                icon: Theme.glyph.brightness
                text: Status.brightness
                cursorShape: Qt.ArrowCursor
                onScrolled: steps => Status.stepBrightness(steps)
            }

            Module {
                id: bat
                seamLeft: true
                visible: Status.hasBattery
                readonly property color level: Status.charging ? Theme.green
                    : Status.batteryPercent <= 15 ? Theme.red
                    : Status.batteryPercent <= 30 ? Theme.yellow
                    : Theme.fgDark
                icon: Status.charging ? Theme.glyph.batteryCharging
                    : Theme.glyph.battery[Math.max(0, Math.min(9, Math.ceil(Status.batteryPercent / 10) - 1))]
                iconColor: level
                // low-power / performance get a suffix; balanced stays quiet
                text: Status.batteryPercent
                    + (Status.powerProfile === "low-power" ? " eco"
                       : Status.powerProfile === "performance" ? " perf" : "")
                textColor: Status.batteryPercent <= 30 && !Status.charging ? level : Theme.fg
                cursorShape: Qt.ArrowCursor

                BatteryCard { anchorItem: bat }
            }

            Module {
                id: net
                seamLeft: true
                icon: Status.network === "" ? Theme.glyph.wifiOff
                    : Status.netDevice.startsWith("e") ? Theme.glyph.ethernet
                    : Theme.glyph.wifi
                // cyan: the network family's hue (the VPN shares it)
                iconColor: Status.network === "" ? Theme.red : Theme.cyan
                // the connection (wifi) name, cut short if it's long
                text: Status.network.length > 20 ? Status.network.slice(0, 19) + "…" : Status.network
                onLeftClicked: Status.inTerminal(["nmtui"])

                NetCard { anchorItem: net }
            }

            // left click: netbird, right click: mullvad
            Module {
                id: vpn
                seamLeft: true
                icon: Status.vpnState === "disconnected" ? Theme.glyph.vpnOff : Theme.glyph.vpnOn
                iconColor: Theme.stateColor(Status.vpnState)
                // which are up (or coming up): NB, MV, NB+MV; nothing when off
                text: Status.vpnLabel === "off" ? ""
                    : Status.vpnLabel.replace("netbird", "NB").replace("mullvad", "MV")
                textColor: Theme.stateColor(Status.vpnState)
                onLeftClicked: Status.toggleVpn("netbird")
                onRightClicked: Status.toggleVpn("mullvad")

                VpnCard { anchorItem: vpn }
            }

            Module {
                seamLeft: true
                text: Niri.layoutShort
                textColor: Theme.fgDark
                onLeftClicked: Niri.action(["switch-layout", "next"])
            }

            // notifications. Click: center, right-click: do-not-disturb
            Module {
                seamLeft: true
                icon: Notifs.dnd ? Theme.glyph.bellOff : Notifs.count > 0 ? Theme.glyph.bellBadge : Theme.glyph.bell
                iconColor: Notifs.dnd ? Theme.yellow
                    : Notifs.centerOpen || Notifs.count > 0 ? Theme.fg
                    : Theme.fgDark
                text: Notifs.count > 0 ? Notifs.count : ""
                onLeftClicked: Notifs.toggleCenter()
                onRightClicked: Notifs.dnd = !Notifs.dnd
            }

            // idle inhibitor: yellow while the screen is kept awake
            Module {
                seamLeft: true
                icon: Status.idleInhibited ? Theme.glyph.awake : Theme.glyph.sleepy
                iconColor: Status.idleInhibited ? Theme.yellow : Theme.subtext
                onLeftClicked: Status.idleInhibited = !Status.idleInhibited
            }

            Tile {
                seamLeft: true
                visible: tray.count > 0
                Tray { id: tray }
            }

            // date + time, last on the right. Click switches the date (and the
            // workspace numerals) between Tue 3 Nov and 十一月三日 火曜日;
            // hover shows the world clock
            MouseArea {
                id: clockArea
                implicitWidth: dateTime.implicitWidth + 24
                implicitHeight: Theme.tileHeight
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Status.japaneseDate = !Status.japaneseDate

                WorldClock { anchorItem: clockArea }

                Rectangle {
                    anchors.fill: parent
                    color: clockArea.containsMouse ? Theme.bgHighlight : Theme.tile
                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                Row {
                    id: dateTime
                    anchors.centerIn: parent
                    spacing: 10

                    Label {
                        anchors.baseline: time.baseline
                        text: Status.japaneseDate ? Theme.kanjiDate(clock.date) : Theme.englishDate(clock.date)
                        color: Theme.fgDark
                        font.family: Status.japaneseDate ? Theme.japanese : Theme.sans
                        font.pixelSize: 13
                    }
                    Mono {
                        id: time
                        text: Qt.formatTime(clock.date, "hh:mm")
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                }

                Seams { atLeft: true }
            }
        }
    }
}
