import ThemeModule 1.0
import QtQuick

Rectangle {
    id: root
    property string text: ""
    property int count: -1
    property bool checked: false
    property color tone: Theme.accent
    signal clicked()

    implicitWidth: row.implicitWidth + 28
    implicitHeight: 34
    radius: height / 2
    color: checked ? Qt.rgba(tone.r, tone.g, tone.b, 0.16)
                   : (area.containsMouse ? Theme.surfaceHover : Theme.surface)
    border.color: checked ? tone : Theme.border
    border.width: 1
    scale: area.pressed ? 0.97 : 1.0
    Behavior on color { ColorAnimation { duration: Theme.animFast } }
    Behavior on scale { NumberAnimation { duration: 80 } }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 7
        Text {
            text: root.text
            color: root.checked ? root.tone : Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall + 1
            font.bold: root.checked
        }
        Rectangle {
            visible: root.count >= 0
            width: Math.max(18, cnt.implicitWidth + 8)
            height: 18
            radius: 9
            color: root.checked ? Qt.rgba(root.tone.r, root.tone.g, root.tone.b, 0.25)
                                : Theme.surfaceActive
            anchors.verticalCenter: parent.verticalCenter
            Text {
                id: cnt
                anchors.centerIn: parent
                text: root.count
                color: root.checked ? root.tone : Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.bold: true
            }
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
