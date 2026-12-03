import ThemeModule 1.0
import QtQuick
import QtQuick.Controls

TextField {
    id: root

    color: Theme.textPrimary
    placeholderTextColor: Theme.textMuted
    selectionColor: Theme.accent
    selectedTextColor: Theme.textOnAccent
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeNormal
    leftPadding: 14
    rightPadding: 14
    selectByMouse: true

    background: Rectangle {
        implicitHeight: 40
        radius: Theme.radiusMedium
        color: root.activeFocus ? Theme.surfaceHover : Theme.background
        border.width: 1
        border.color: root.activeFocus ? Theme.accent : Theme.border
        Behavior on border.color { ColorAnimation { duration: Theme.animFast } }
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }
}
