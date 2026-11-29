import ThemeModule 1.0
import QtQuick

Item {
    id: root
    property bool checked: false
    property string text: ""
    signal toggled()

    implicitWidth: row.implicitWidth
    implicitHeight: 28

    Row {
        id: row
        spacing: 12
        anchors.verticalCenter: parent.verticalCenter

        Rectangle {
            width: 44
            height: 24
            radius: 12
            color: root.checked ? Theme.accent : Theme.surfaceActive
            Behavior on color { ColorAnimation { duration: Theme.animFast } }
            Rectangle {
                y: 3
                x: root.checked ? 23 : 3
                width: 18
                height: 18
                radius: 9
                color: "#ffffff"
                Behavior on x { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.text !== ""
            text: root.text
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeNormal
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.checked = !root.checked
            root.toggled()
        }
    }
}
