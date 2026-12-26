import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

// The bar along the top edge as an instrument rack: panels (Panel.qml,
// Module.qml) on a darker rail, each a caps label over a readout, levels
// with a meter along the foot. Panels in a group sit Theme.panelGap apart,
// groups Theme.groupGap. Left is where you are, right is the machine:
//   WORKSPACE  COLUMNS │ NOW PLAYING ......... KERNEL NEWS UPDATES PACNEW FW │ MIC VOL │
//   BRI BAT │ WIFI VPN │ KB NOTIF IDLE POWER │ tray │ SAT 05 DEC  UTC
// Docked (Theme.barGap 0: full width, flush, no shadow) or floating.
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

    // the extra space before the first panel of a group
    readonly property int groupSpace: Theme.groupGap - Theme.panelGap

    Card {
        id: card
        x: Theme.barGap
        y: Theme.barGap
        width: bar.width - 2 * Theme.barGap
        height: Theme.barSize
        shadow: !Theme.barDocked
        color: Theme.rail
        border.width: 0

        // one row across the bar; now playing (or, without a player, a gap)
        // takes the free middle
        RowLayout {
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
            }
            spacing: Theme.panelGap

            // ---- left: workspaces, column map ------------------------------

            Panel {
                label: "workspace"
                Workspaces {
                    output: bar.output
                    // number bottom -> panel foot
                    footGap: (Theme.tileHeight - parent.parent.height) / 2 - 2
                }
            }

            Panel {
                label: "columns"
                // only while the active workspace has columns
                visible: columnMap.columns.length > 0
                ColumnMap {
                    id: columnMap
                    output: bar.output
                    outputWidth: bar.screen.width
                    implicitHeight: 12
                }
            }

            // ---- middle: now playing ---------------------------------------
            Media {
                id: media
                Layout.leftMargin: bar.groupSpace
                Layout.fillWidth: true
                // all of the free middle, regardless of the title's width
                // (which in turn follows the panel's width: no loop)
                Layout.preferredWidth: 0
                Layout.minimumWidth: 160
                visible: player !== null
            }
            Item {
                Layout.fillWidth: true
                visible: !media.visible
            }

            // ---- right: system, audio, power, network, misc, tray, clock ---
            // -- system: kernel, then what needs doing (each only when there's
            // something): news, updates, pacnew, firmware
            // the running kernel; REBOOT in yellow once linux was upgraded under it
            Module {
                Layout.leftMargin: bar.groupSpace
                label: Status.kernelStale ? "reboot" : "kernel"
                labelColor: Status.kernelStale ? Theme.yellow : Theme.fgDark
                text: Status.kernel
                textColor: Status.kernelStale ? Theme.yellow : Theme.fgDark
                cursorShape: Qt.ArrowCursor
            }

            // Arch news since the last full upgrade, to read before updating.
            // hover: the titles; click: the post (or the news page for several)
            Module {
                id: news
                visible: Status.newsList.length > 0
                label: "news"
                labelColor: Theme.yellow
                text: Status.newsList.length
                onLeftClicked: Status.openNews()

                ListCard {
                    anchorItem: news
                    title: "Arch news"
                    aside: "since the last upgrade"
                    footer: "click to read"
                    nameWidth: 330
                    rows: Status.newsList.map(n => ({
                        name: n.title,
                        detail: Qt.formatDate(new Date(n.date), "d MMM").toLowerCase()
                    }))
                }
            }

            // hover: the package list; click: paru
            Module {
                id: updates
                visible: Status.updates > 0
                label: "updates"
                labelColor: Theme.orange
                text: Status.updates
                onLeftClicked: Status.runUpdates()

                UpdatesCard { anchorItem: updates }
            }

            // unmerged config files; hover: the paths, click: pacdiff
            Module {
                id: pacnew
                visible: Status.pacnewList.length > 0
                label: "pacnew"
                labelColor: Theme.orange
                text: Status.pacnewList.length
                onLeftClicked: Status.runPacdiff()

                ListCard {
                    anchorItem: pacnew
                    title: "Unmerged config"
                    aside: Status.pacnewList.length + " files"
                    footer: "click to merge with pacdiff"
                    rows: Status.pacnewList.map(p => ({ name: p }))
                }
            }

            // firmware from fwupd; hover: device, old → new (red: fixes CVEs
            // or marked urgent), click: fwupdmgr update
            Module {
                id: firmware
                visible: Status.firmwareList.length > 0
                readonly property bool urgent: Status.firmwareList.some(f => f.urgent)
                label: "fw"
                labelColor: urgent ? Theme.red : Theme.orange
                text: Status.firmwareList.length
                onLeftClicked: Status.runFirmwareUpdate()

                ListCard {
                    anchorItem: firmware
                    title: "Firmware"
                    aside: Status.firmwareList.length + " pending"
                    footer: "click to update with fwupdmgr"
                    nameWidth: 200
                    rows: Status.firmwareList.map(f => ({
                        name: f.name,
                        detail: f.from + " → " + f.to,
                        color: f.urgent ? Theme.red : Theme.fg
                    }))
                }
            }

            // -- audio: mic, output
            // click: mute toggle, scroll: level. A live mic is yellow so it's noticed.
            Module {
                id: mic
                Layout.leftMargin: bar.groupSpace
                label: "mic"
                labelColor: Status.micMuted ? Theme.fgDark : Theme.yellow
                text: Status.micMuted ? "off" : Math.round(Status.micVolume * 100)
                textColor: Status.micMuted ? Theme.subtext : Theme.yellow
                meter: Status.micMuted ? -1 : Status.micVolume
                meterColor: Theme.yellow
                onLeftClicked: Status.toggleMuted(Status.source)
                onRightClicked: Status.runApp(["pwvucontrol"])
                onScrolled: steps => Status.stepVolume(Status.source, steps)

                AudioCard {
                    anchorItem: mic
                    node: Status.source
                    input: true
                }
            }

            Module {
                id: vol
                label: "vol"
                text: Status.muted ? "mute" : Math.round(Status.volume * 100)
                textColor: Status.muted ? Theme.subtext : Theme.fg
                meter: Status.volume
                meterColor: Status.muted ? Theme.gutter : Theme.fg
                onLeftClicked: Status.runApp(["pwvucontrol"])
                onRightClicked: Status.toggleMuted(Status.sink)
                onScrolled: steps => Status.stepVolume(Status.sink, steps)

                AudioCard {
                    anchorItem: vol
                    node: Status.sink
                }
            }

            // -- power: brightness, battery
            Module {
                Layout.leftMargin: bar.groupSpace
                visible: Status.brightness >= 0
                label: "bri"
                text: Status.brightness
                meter: Status.brightness / 100
                meterColor: Theme.yellow
                cursorShape: Qt.ArrowCursor
                onScrolled: steps => Status.stepBrightness(steps)
            }

            Module {
                id: bat
                // starts the group itself when there's no backlight
                Layout.leftMargin: Status.brightness < 0 ? bar.groupSpace : 0
                visible: Status.hasBattery
                readonly property color level: Status.charging ? Theme.green
                    : Status.batteryPercent <= 15 ? Theme.red
                    : Status.batteryPercent <= 30 ? Theme.yellow
                    : Theme.green
                // charging / low-power / performance join the label; balanced stays quiet
                label: "bat" + (Status.charging ? " · ac"
                    : Status.powerProfile === "low-power" ? " · eco"
                    : Status.powerProfile === "performance" ? " · perf" : "")
                labelColor: Status.charging ? Theme.green : Theme.fgDark
                text: Status.batteryPercent
                textColor: Status.batteryPercent <= 30 && !Status.charging ? level : Theme.fg
                meter: Status.batteryPercent / 100
                meterColor: level
                cursorShape: Qt.ArrowCursor

                BatteryCard { anchorItem: bat }
            }

            // -- network: connection, vpn (cyan is the family's hue)
            Module {
                id: net
                Layout.leftMargin: bar.groupSpace
                label: Status.network === "" ? "offline"
                    : Status.netDevice.startsWith("e") ? "eth" : "wifi"
                labelColor: Status.network === "" ? Theme.red : Theme.cyan
                // the connection (wifi) name, cut short if it's long;
                // NetworkManager's default "Wired connection 1" is just "wired"
                text: Status.network === "" ? "none"
                    : /^Wired connection \d+$/.test(Status.network) ? "wired"
                    : Status.network.length > 20 ? Status.network.slice(0, 19) + "…" : Status.network
                textColor: Status.network === "" ? Theme.subtext : Theme.fg
                onLeftClicked: Status.inTerminal(["nmtui"])

                NetCard { anchorItem: net }
            }

            // left click: netbird, right click: mullvad
            Module {
                id: vpn
                label: "vpn"
                labelColor: Status.vpnState === "disconnected" ? Theme.fgDark : Theme.stateColor(Status.vpnState)
                // which are up (or coming up): NB, MV, NB+MV
                text: Status.vpnLabel === "off" ? "off"
                    : Status.vpnLabel.replace("netbird", "NB").replace("mullvad", "MV")
                textColor: Status.vpnLabel === "off" ? Theme.subtext : Theme.stateColor(Status.vpnState)
                onLeftClicked: Status.toggleVpn("netbird")
                onRightClicked: Status.toggleVpn("mullvad")

                VpnCard { anchorItem: vpn }
            }

            // -- misc: keyboard layout, notifications, keep-awake
            Module {
                Layout.leftMargin: bar.groupSpace
                label: "kb"
                text: Niri.layoutShort
                onLeftClicked: Niri.action(["switch-layout", "next"])
            }

            // click: center, right-click: do-not-disturb
            Module {
                label: Notifs.dnd ? "dnd" : "notif"
                labelColor: Notifs.dnd ? Theme.yellow : Theme.fgDark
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
                label: "idle"
                labelColor: Status.idleInhibited ? Theme.yellow : Theme.fgDark
                icon: Status.idleInhibited ? Theme.glyph.awake : Theme.glyph.sleepy
                iconColor: Status.idleInhibited ? Theme.yellow : Theme.subtext
                text: Status.idleInhibited ? "awake" : "auto"
                textColor: Status.idleInhibited ? Theme.yellow : Theme.subtext
                onLeftClicked: Status.idleInhibited = !Status.idleInhibited
            }

            // the power menu (power/PowerMenu.qml): lock, sleep, log out,
            // restart, shut down
            Module {
                label: "power"
                labelColor: Power.open ? Theme.accent : Theme.fgDark
                icon: Theme.glyph.power
                iconColor: Power.open ? Theme.accent : Theme.subtext
                onLeftClicked: Power.open = !Power.open
            }

            Panel {
                Layout.leftMargin: bar.groupSpace
                visible: tray.count > 0
                Tray { id: tray }
            }

            // the date over two times, local and UTC, each with its zone. Click
            // switches the date (and the workspace numerals) between SAT 5 DEC
            // and 十二月五日 土曜日; hover shows the world clock
            Module {
                id: clockPanel
                Layout.leftMargin: bar.groupSpace
                onLeftClicked: Status.japaneseDate = !Status.japaneseDate

                WorldClock { anchorItem: clockPanel }

                Column {
                    spacing: 1

                    Caps {
                        text: Status.japaneseDate ? Theme.kanjiDate(clock.date) : Theme.englishDate(clock.date)
                        font.family: Status.japaneseDate ? Theme.japanese : Theme.sans
                        font.pixelSize: Theme.capsSize + (Status.japaneseDate ? 1 : 0)
                        font.letterSpacing: Status.japaneseDate ? 0 : 1.2
                    }
                    Row {
                        spacing: 14

                        // 13:32 CET: "t" is the system zone's abbreviation, so
                        // it follows DST (CEST) and travel
                        Row {
                            spacing: 5
                            Mono {
                                id: localTime
                                text: Qt.formatTime(clock.date, "hh:mm")
                                font.pixelSize: Theme.clockSize
                                font.weight: Font.DemiBold
                            }
                            Caps {
                                anchors.baseline: localTime.baseline
                                text: Qt.formatTime(clock.date, "t")
                                color: Theme.subtext
                            }
                        }
                        // 12:32 UTC, from "2026-12-05T12:32:00.000Z"
                        Row {
                            spacing: 5
                            Mono {
                                id: utcTime
                                text: clock.date.toISOString().slice(11, 16)
                                color: Theme.fgDark
                                font.pixelSize: Theme.clockSize
                            }
                            Caps {
                                anchors.baseline: utcTime.baseline
                                text: "utc"
                                color: Theme.subtext
                            }
                        }
                    }
                }
            }
        }
    }
}
