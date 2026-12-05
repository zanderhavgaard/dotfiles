import QtQuick
import qs

// HoverCard with label / value rows, labels in caps like the bar's.
// rows: [{ label, value, color?, meter?, meterColor? }]; meter (0..1) draws a
// level bar between label and value, in meterColor (else color); a row with
// label "" draws a separator.
HoverCard {
    id: root

    property var rows: []

    cardWidth: 340

    Repeater {
        model: root.rows

        delegate: Item {
            id: row
            required property var modelData
            readonly property bool separator: modelData.label === ""
            width: root.cardWidth
            height: separator ? 11 : 23

            Rectangle {
                visible: row.separator
                anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
                anchors.leftMargin: Theme.inset
                anchors.rightMargin: Theme.inset
                height: 1
                color: Theme.bgHighlight
            }

            readonly property bool metered: modelData.meter !== undefined

            Caps {
                id: label
                visible: !row.separator
                anchors { left: parent.left; leftMargin: Theme.inset; verticalCenter: parent.verticalCenter }
                width: 96
                elide: Text.ElideRight
                text: row.modelData.label
            }
            Rectangle {
                visible: row.metered
                anchors {
                    left: label.right
                    right: value.left
                    rightMargin: 12
                    verticalCenter: parent.verticalCenter
                }
                height: 4
                color: Theme.bgHighlight

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, row.modelData.meter ?? 0))
                    height: parent.height
                    color: row.modelData.meterColor ?? row.modelData.color ?? Theme.fg
                }
            }
            Mono {
                id: value
                visible: !row.separator
                anchors {
                    right: parent.right
                    rightMargin: Theme.inset
                    verticalCenter: parent.verticalCenter
                }
                // a metered row's value keeps to its own width, beside the meter,
                // leaving the meter at least 28px (+12 gap) before it's cut short
                width: row.metered
                    ? Math.min(implicitWidth, parent.width - 2 * Theme.inset - label.width - 40)
                    : parent.width - 2 * Theme.inset - label.width
                horizontalAlignment: Text.AlignRight
                elide: Text.ElideMiddle
                text: row.modelData.value ?? ""
                color: row.modelData.color ?? Theme.fg
            }
        }
    }
}
