import ThemeModule 1.0
import QtQuick
import QtQuick.Layouts

Surface {
    id: root
    property string label: ""
    property var value: 0
    property color tone: Theme.textPrimary

    Layout.fillWidth: true
    Layout.preferredWidth: 100
    implicitHeight: 78
    shadow: false

    Column {
        anchors.centerIn: parent
        spacing: 2
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.value
            color: root.tone
            font.family: Theme.fontFamily
            font.pixelSize: 26
            font.bold: true
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
        }
    }
}
