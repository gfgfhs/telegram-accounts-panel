import ThemeModule 1.0
import QtQuick

// Сегментированный переключатель. options: [{ key: "a", label: "A" }, ...]
Rectangle {
    id: root
    property var options: []
    property string current: ""
    signal picked(string key)

    implicitWidth: row.implicitWidth + 8
    implicitHeight: 40
    radius: Theme.radiusMedium
    color: Theme.background
    border.color: Theme.border
    border.width: 1

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 4

        Repeater {
            model: root.options
            delegate: Rectangle {
                required property var modelData
                width: lbl.implicitWidth + 28
                height: 32
                radius: 8
                color: root.current === modelData.key ? Theme.surfaceActive : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.animFast } }

                Text {
                    id: lbl
                    anchors.centerIn: parent
                    text: modelData.label
                    color: root.current === modelData.key ? Theme.accent : Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeNormal
                    font.bold: root.current === modelData.key
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.current = modelData.key
                        root.picked(modelData.key)
                    }
                }
            }
        }
    }
}
