import ThemeModule 1.0
import QtQuick
import QtQuick.Layouts

// Индикатор шагов мастера
RowLayout {
    id: root
    property var steps: []
    property int current: 0
    signal picked(int index)
    spacing: 0

    Repeater {
        model: root.steps
        delegate: RowLayout {
            id: item
            required property int index
            required property string modelData
            readonly property bool done: index < root.current
            readonly property bool now: index === root.current
            spacing: 10

            Rectangle {
                Layout.preferredWidth: 30
                Layout.preferredHeight: 30
                radius: 15
                color: item.done ? Theme.success : (item.now ? Theme.accent : Theme.surfaceHover)
                Behavior on color { ColorAnimation { duration: Theme.animFast } }
                Text {
                    anchors.centerIn: parent
                    text: item.done ? "\uE73E" : (item.index + 1)
                    font.family: item.done ? Theme.iconFont : Theme.fontFamily
                    font.pixelSize: item.done ? 13 : Theme.fontSizeNormal
                    font.bold: true
                    color: (item.done || item.now) ? Theme.textOnAccent : Theme.textMuted
                }
                MouseArea {
                    anchors.fill: parent
                    enabled: item.done
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(item.index)
                }
            }
            Text {
                text: item.modelData
                color: item.now ? Theme.textPrimary : Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeNormal
                font.bold: item.now
            }
            Rectangle {
                visible: item.index < root.steps.length - 1
                Layout.preferredWidth: 48
                Layout.preferredHeight: 2
                Layout.leftMargin: 6
                Layout.rightMargin: 6
                color: item.done ? Theme.success : Theme.border
            }
        }
    }
}
