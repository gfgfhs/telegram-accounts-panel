import ThemeModule 1.0
import QtQuick
import QtQuick.Controls

TextField {
    id: root

    placeholderText: "Поиск…"
    color: Theme.textPrimary
    placeholderTextColor: Theme.textMuted
    selectionColor: Theme.accent
    selectedTextColor: Theme.textOnAccent
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeNormal
    leftPadding: 40
    rightPadding: 14
    selectByMouse: true

    background: Rectangle {
        implicitHeight: 40
        radius: Theme.radiusMedium
        color: root.activeFocus ? Theme.surfaceHover : Theme.surface
        border.width: 1
        border.color: root.activeFocus ? Theme.accent : Theme.border
        Behavior on border.color { ColorAnimation { duration: Theme.animFast } }
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        text: "\uE721"
        font.family: Theme.iconFont
        font.pixelSize: 14
        color: root.activeFocus ? Theme.accent : Theme.textMuted
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }
}
