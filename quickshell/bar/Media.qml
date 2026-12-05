import QtQuick
import qs
import qs.services

// Now playing, as a panel: "NOW PLAYING · 2:41 / 5:30" (or PAUSED) in
// purple over the title and artist (cut short), the track's progress as the
// meter. Bar.qml stretches it across the bar's free middle, so the meter is
// a long progress line. Click: play/pause, right-click: next, scroll: skip.
// Bar.qml hides it while there's no player.
Module {
    id: root

    readonly property var player: Status.player
    readonly property bool timed: player !== null && player.length > 0
    // the panel's room, less its padding; at most 460
    property real maxTitleWidth: Math.min(460, width - 28)

    // `player &&` inline, not just `timed`: when the player goes away, these can
    // re-evaluate before `timed` does (seen as TypeErrors on player.position)
    label: (player && player.isPlaying ? "now playing" : "paused")
        + (player && timed ? " · " + Theme.trackTime(player.position) + " / " + Theme.trackTime(player.length) : "")
    labelColor: Theme.purple
    meter: player && timed ? Math.max(0, Math.min(1, player.position / player.length)) : -1
    meterColor: Theme.purple

    onLeftClicked: if (player.canTogglePlaying) player.togglePlaying()
    onRightClicked: if (player.canGoNext) player.next()
    onScrolled: steps => {
        if (steps < 0 && player.canGoNext) player.next();
        else if (steps > 0 && player.canGoPrevious) player.previous();
    }

    // MPRIS doesn't push position updates; ask for them while playing
    Timer {
        running: root.player !== null && root.player.isPlaying
        interval: 1000
        repeat: true
        onTriggered: root.player.positionChanged()
    }

    // title, then the artist; together they stay under maxTitleWidth
    Row {
        spacing: 8

        Label {
            id: title
            width: Math.min(implicitWidth, root.maxTitleWidth)
            elide: Text.ElideRight
            text: root.player ? root.player.trackTitle || root.player.identity : ""
            font.pixelSize: Theme.readoutSize + 1
        }
        Label {
            visible: text !== "" && title.width < root.maxTitleWidth - 40
            width: Math.min(implicitWidth, root.maxTitleWidth - title.width)
            elide: Text.ElideRight
            text: root.player ? root.player.trackArtist : ""
            color: Theme.subtext
            font.pixelSize: Theme.readoutSize + 1
        }
    }

    MediaCard { anchorItem: root }
}
