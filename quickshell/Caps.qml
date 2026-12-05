import QtQuick

// The rack bar's small caps label (bar/Panel.qml), also used for card
// headers and row labels.
Label {
    color: Theme.fgDark
    font.pixelSize: Theme.capsSize
    font.weight: Font.DemiBold
    font.letterSpacing: 1.2
    font.capitalization: Font.AllUppercase
}
