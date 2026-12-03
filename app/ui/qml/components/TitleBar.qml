import ThemeModule 1.0
import QtQuick
import QtQuick.Layouts
import QtQuick.Window

// Собственная панель заголовка для безрамочного окна
Rectangle {
    id: root
    property var window
    property string title: ""
    readonly property bool maximized: window !== null && window !== undefined
                                      && window.visibility === Window.Maximized

    implicitHeight: 40
    color: Theme.sidebar

    function toggleMax() {
        if (!window) return
        if (window.visibility === Window.Maximized) window.showNormal()
        else window.showMaximized()
    }

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Theme.border
    }

    component CaptionButton: Rectangle {
        id: cb
        property string glyph: ""
        property bool danger: false
        signal clicked()

        Layout.preferredWidth: 48
        Layout.fillHeight: true
        color: area.containsMouse ? (danger ? Theme.error : Theme.surfaceHover) : "transparent"
        Behavior on color { ColorAnimation { duration: 80 } }

        Text {
            anchors.centerIn: parent
            text: cb.glyph
            font.family: Theme.iconFont
            font.pixelSize: 11
            color: (cb.danger && area.containsMouse) ? "#ffffff" : Theme.textSecondary
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            onClicked: cb.clicked()
        }
    }

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            Row {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: 14
                spacing: 8

                Rectangle {
                    width: 8
                    height: 8
                    radius: 4
                    color: Theme.accent
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text {
                    text: root.title
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall + 1
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
            DragHandler {
                target: null
                onActiveChanged: if (active && root.window) root.window.startSystemMove()
            }
            TapHandler {
                acceptedButtons: Qt.LeftButton
                onDoubleTapped: root.toggleMax()
            }
        }

        CaptionButton { glyph: "\uE921"; onClicked: root.window.showMinimized() }
        CaptionButton { glyph: root.maximized ? "\uE923" : "\uE922"; onClicked: root.toggleMax() }
        CaptionButton { glyph: "\uE8BB"; danger: true; onClicked: root.window.close() }
    }
}
