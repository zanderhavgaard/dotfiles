import QtQuick
import QtQuick.Layouts
import qs

// A clickable panel (Panel.qml): caps label, then an icon and/or a short
// value, or custom children in their place. Hover lifts it when it's
// clickable (cursorShape stays the pointing hand); scrollable; a HoverCard
// child follows containsMouse.
WheelArea {
    id: root

    default property alias content: panel.content
    property alias label: panel.label
    property alias labelColor: panel.labelColor
    property alias labelFont: panel.labelFont
    property alias meter: panel.meter
    property alias meterColor: panel.meterColor
    property string icon
    property string text
    property color iconColor: Theme.fgDark
    property color textColor: Theme.fg

    signal leftClicked
    signal rightClicked

    implicitWidth: panel.implicitWidth
    implicitHeight: panel.implicitHeight
    // in the bar's RowLayout, never squeezed below the readout (Media opts out)
    Layout.minimumWidth: implicitWidth
    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    cursorShape: Qt.PointingHandCursor

    onClicked: mouse => mouse.button === Qt.RightButton ? rightClicked() : leftClicked()

    Panel {
        id: panel
        anchors.fill: parent
        lit: root.containsMouse && root.cursorShape === Qt.PointingHandCursor

        Row {
            visible: root.icon !== "" || root.text !== ""
            spacing: 6

            Icon {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.icon !== ""
                text: root.icon
                color: root.iconColor
                font.pixelSize: Theme.readoutSize + 3
            }
            Mono {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.text !== ""
                text: root.text
                color: root.textColor
                font.pixelSize: Theme.readoutSize
            }
        }
    }
}
