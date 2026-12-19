import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.services

// The power menu (actions in services/Power.qml), centred like the launcher
// over a dimmed desktop. Arrows / Tab move, Enter or the action's letter
// runs it, Esc or a click outside closes. Log out, restart and shut down ask
// twice: the first activation arms the row (red, "again"), the second runs it.
Scope {
    LazyLoader {
        active: Power.open

        PanelWindow {
            id: win

            property int selected: 1          // sleep
            property string armed: ""         // id of the action waiting for its second go

            onSelectedChanged: armed = ""

            function activate(i) {
                const a = Power.actions[i];
                selected = i;
                if (a.confirm && armed !== a.id) {
                    armed = a.id;
                    return;
                }
                Power.run(a.id);
            }

            function step(n) {
                const len = Power.actions.length;
                selected = ((selected + n) % len + len) % len;
            }

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            exclusionMode: ExclusionMode.Ignore
            color: Qt.alpha(Theme.bgDark, 0.35)   // dims the desktop
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "qs-power"

            // click outside the card closes
            MouseArea {
                anchors.fill: parent
                onClicked: Power.open = false
            }

            Card {
                id: card
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round(parent.height * 0.18)
                width: 340
                height: content.implicitHeight
                focus: true

                Keys.onPressed: event => {
                    const k = event.key;
                    if (k === Qt.Key_Escape) {
                        Power.open = false;
                    } else if (k === Qt.Key_Up || k === Qt.Key_Backtab) {
                        win.step(-1);
                    } else if (k === Qt.Key_Down || k === Qt.Key_Tab) {
                        win.step(1);
                    } else if (k === Qt.Key_Return || k === Qt.Key_Enter) {
                        win.activate(win.selected);
                    } else {
                        const i = Power.actions.findIndex(a => a.key === event.text.toUpperCase());
                        if (i < 0 || event.text === "") return;
                        win.activate(i);
                    }
                    event.accepted = true;
                }

                // swallow clicks so they don't reach the close-on-click area
                MouseArea {
                    anchors.fill: parent
                }

                Column {
                    id: content
                    width: parent.width

                    CardHeader {
                        title: "Power"
                    }

                    Column {
                        width: parent.width
                        topPadding: 8
                        bottomPadding: 8
                        leftPadding: 8
                        rightPadding: 8
                        spacing: 2

                        Repeater {
                            model: Power.actions

                            delegate: Rectangle {
                                id: row
                                required property var modelData
                                required property int index
                                readonly property bool isSelected: index === win.selected
                                readonly property bool isArmed: win.armed === modelData.id
                                readonly property color tint: isArmed ? Theme.red : Theme.fg

                                width: parent.width - 16
                                height: 40
                                radius: Theme.radiusSmall
                                color: isArmed ? Qt.alpha(Theme.red, 0.15)
                                    : isSelected ? Theme.bgVisual : "transparent"

                                MouseArea {
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: win.selected = row.index
                                    onClicked: win.activate(row.index)
                                }

                                Icon {
                                    id: glyph
                                    anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                    width: 20
                                    text: row.modelData.glyph
                                    color: row.isArmed ? Theme.red : row.isSelected ? Theme.accent : Theme.fgDark
                                    font.pixelSize: 17
                                }
                                Label {
                                    anchors { left: glyph.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                                    text: row.modelData.label
                                    color: row.tint
                                    font.pixelSize: 13
                                    font.weight: Font.Medium
                                }
                                // the letter, or what the armed row is waiting for
                                Caps {
                                    anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                                    text: row.isArmed ? "again to confirm" : row.modelData.key
                                    color: row.isArmed ? Theme.red : row.isSelected ? Theme.fg : Theme.subtext
                                }
                            }
                        }
                    }

                    // footer: key hints in caps, the key bright
                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.bgHighlight
                    }
                    Item {
                        width: parent.width
                        height: 30

                        Row {
                            anchors { left: parent.left; leftMargin: 20; verticalCenter: parent.verticalCenter }
                            spacing: 18

                            Repeater {
                                model: [["↵", "run"], ["⇥", "next"], ["esc", "close"]]
                                delegate: Row {
                                    required property var modelData
                                    spacing: 6
                                    Caps { text: modelData[0]; color: Theme.fg }
                                    Caps { text: modelData[1]; color: Theme.subtext }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
