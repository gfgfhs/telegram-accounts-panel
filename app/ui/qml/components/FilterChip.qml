import ThemeModule 1.0
import QtQuick

Rectangle {
    id: root
    property string text: ""
    property int count: -1
    property bool checked: false
    property color tone: Theme.accent
    signal clicked()

    implicitWidth: row.implicitWidth + 26
    implicitHeight: 32
    radius: height / 2
    color: checked ? Qt.rgba(tone.r, tone.g, tone.b, 0.18)
                   : (area.containsMouse ? Theme.surfaceHover : "transparent")
    border.color: checked ? tone : Theme.border
    border.width: 1
    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Text {
            text: root.text
            color: root.checked ? root.tone : Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall + 1
            font.bold: root.checked
        }
        Text {
            visible: root.count >= 0
            text: root.count
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
