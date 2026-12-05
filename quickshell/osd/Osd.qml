import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Wayland
import qs
import qs.services

// A card on screen for a moment:
//  - levels: volume / mic / brightness as a bar (bottom centre)
//  - media: play state + track when the player changes track or pauses
//    (top-right corner, under the bar)
// Volume and mic are watched directly. Brightness has no change signal, so
// niri's brightness binds call `qs ipc call osd brightness` after brightnessctl.
Scope {
    id: root

    property string mode: "level"   // level | media
    property string kind: "vol"
    property real level: 0
    property bool muted: false
    property bool shown: false
    property bool armed: false   // ignore the initial syncs at startup

    function showLevel(k, v, m) {
        if (!armed) return;
        mode = "level";
        kind = k;
        level = Math.max(0, Math.min(1, v));
        muted = m;
        shown = true;
        hide.restart();
    }

    function showMedia() {
        if (!armed || !player || player.trackTitle === "") return;
        mode = "media";
        shown = true;
        hide.restart();
    }

    Timer {
        interval: 2000
        running: true
        onTriggered: root.armed = true
    }

    Timer {
        id: hide
        interval: root.mode === "media" ? 3000 : 1500
        onTriggered: root.shown = false
    }

    // ---- levels ----------------------------------------------------------
    Connections {
        target: Status.audioReady ? Status.sink.audio : null
        function onVolumeChanged() { root.showLevel("vol", Status.volume, Status.muted); }
        function onMutedChanged() { root.showLevel("vol", Status.volume, Status.muted); }
    }

    Connections {
        target: Status.micReady ? Status.source.audio : null
        function onVolumeChanged() { root.showLevel("mic", Status.micVolume, Status.micMuted); }
        function onMutedChanged() { root.showLevel("mic", Status.micVolume, Status.micMuted); }
    }

    // Status.brightness only changes on a real change; the poll and the
    // ipc refresh both land here.
    Connections {
        target: Status
        function onBrightnessChanged() {
            if (Status.brightness >= 0) root.showLevel("lum", Status.brightness / 100, false);
        }
    }

    IpcHandler {
        target: "osd"
        function brightness(): void { Status.refreshBrightness(); }
        function media(): void { root.showMedia(); }
    }

    // ---- media -----------------------------------------------------------
    readonly property MprisPlayer player: Status.player

    onPlayerChanged: showMedia()

    Connections {
        target: root.player
        function onTrackTitleChanged() { root.showMedia(); }
        function onIsPlayingChanged() { root.showMedia(); }
    }

    // ---- window ----------------------------------------------------------
    LazyLoader {
        active: root.shown

        PanelWindow {
            // levels sit bottom-centre; media goes top-right under the bar,
            // lined up with the notification popups (same gap, same right edge)
            readonly property bool corner: root.mode === "media"
            anchors.bottom: !corner
            anchors.top: corner
            anchors.right: corner
            margins.bottom: 40 - Theme.shadowPad
            margins.top: Theme.barGap + Theme.barSize + Theme.gap - Theme.shadowPad
            exclusionMode: ExclusionMode.Ignore
            implicitWidth: panel.width + Theme.shadowPad + (corner ? Theme.gap : Theme.shadowPad)
            implicitHeight: panel.height + 2 * Theme.shadowPad
            color: "transparent"
            mask: Region {}   // never takes input
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "qs-osd"

            Card {
                id: panel
                x: Theme.shadowPad
                y: Theme.shadowPad
                width: root.mode === "media" ? 400 : 280
                height: root.mode === "media" ? 58 : 64

                // -- level: like a bar panel, scaled up ---------------------
                //   VOLUME                     MUTED
                //   45
                //   ████████▌▏▏▏▏▏▏▏▏▏  (ten segments)
                Item {
                    id: levelBox
                    visible: root.mode === "level"
                    anchors.fill: parent

                    readonly property color hue: root.kind === "vol" ? Theme.fg : Theme.yellow

                    Caps {
                        id: levelLabel
                        anchors { left: parent.left; leftMargin: 16; top: parent.top; topMargin: 10 }
                        text: root.kind === "lum" ? "brightness" : root.kind === "mic" ? "microphone" : "volume"
                        color: root.kind === "mic" && !root.muted ? Theme.yellow : Theme.fgDark
                    }
                    Caps {
                        anchors { right: parent.right; rightMargin: 16; top: parent.top; topMargin: 10 }
                        visible: root.muted
                        text: "muted"
                        color: Theme.subtext
                    }
                    Mono {
                        anchors { left: parent.left; leftMargin: 16; top: levelLabel.bottom; topMargin: 1 }
                        text: root.muted ? "off" : Math.round(root.level * 100)
                        color: root.muted ? Theme.subtext : Theme.fg
                        font.pixelSize: 20
                        font.weight: Font.DemiBold
                    }

                    // ten segments along the foot, filled up to the level
                    Row {
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
                        height: 5
                        spacing: 2

                        Repeater {
                            model: 10
                            Rectangle {
                                required property int index
                                width: (parent.width - 9 * parent.spacing) / 10
                                height: parent.height
                                color: Theme.bgHighlight

                                Rectangle {
                                    // the part of this segment the level covers
                                    width: root.muted ? 0 : parent.width * Math.max(0, Math.min(1, root.level * 10 - parent.index))
                                    height: parent.height
                                    color: levelBox.hue
                                    Behavior on width { NumberAnimation { duration: 90 } }
                                }
                            }
                        }
                    }
                }

                // -- media: like the bar's now-playing panel -----------------
                //   NOW PLAYING                     FOOYIN
                //   Title  Artist
                //   ▔▔▔▔▔▔▔▔▔▔───────────────────── (progress)
                Item {
                    id: mediaBox
                    visible: root.mode === "media" && root.player !== null
                    anchors.fill: parent

                    readonly property bool timed: root.player !== null && root.player.length > 0

                    Caps {
                        id: mediaLabel
                        anchors { left: parent.left; leftMargin: 16; top: parent.top; topMargin: 11 }
                        text: root.player && root.player.isPlaying ? "now playing" : "paused"
                        color: Theme.purple
                    }
                    Caps {
                        anchors { right: parent.right; rightMargin: 16; top: parent.top; topMargin: 11 }
                        text: root.player ? root.player.identity : ""
                        color: Theme.subtext
                    }
                    Row {
                        anchors { left: parent.left; leftMargin: 16; right: parent.right; rightMargin: 16; top: mediaLabel.bottom; topMargin: 2 }
                        spacing: 8

                        Label {
                            id: mediaTitle
                            width: Math.min(implicitWidth, parent.width)
                            elide: Text.ElideRight
                            text: root.player ? root.player.trackTitle : ""
                            font.pixelSize: 14
                        }
                        Label {
                            visible: text !== "" && mediaTitle.width < parent.width - 40
                            width: Math.min(implicitWidth, parent.width - mediaTitle.width - 8)
                            elide: Text.ElideRight
                            text: root.player ? root.player.trackArtist : ""
                            color: Theme.subtext
                            font.pixelSize: 14
                        }
                    }
                    Rectangle {
                        visible: mediaBox.timed
                        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 1 }
                        height: 2
                        color: Theme.bgHighlight

                        Rectangle {
                            width: root.player && mediaBox.timed ? parent.width * Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0
                            height: parent.height
                            color: Theme.purple
                        }
                    }
                }
            }
        }
    }
}
