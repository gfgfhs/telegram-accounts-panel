import ThemeModule 1.0
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string title: ""
    property string glyph: ""
    property bool active: false
    property int badgeCount: 0
    signal clicked()

    Layout.fillWidth: true
    implicitHeight: 42
    radius: Theme.radiusMedium
    color: active ? Theme.surfaceActive : (area.containsMouse ? Theme.surfaceHover : "transparent")
    Behavior on color { ColorAnimation { duration: Theme.animFast } }

    Rectangle {
        anchors.left: parent.left
        anchors.leftMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 3
        height: root.active ? 20 : 0
        radius: 2
        color: Theme.accent
        Behavior on height { NumberAnimation { duration: Theme.animFast } }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 16
        anchors.rightMargin: 12
        spacing: 12

        Text {
            Layout.preferredWidth: 20
            horizontalAlignment: Text.AlignHCenter
            text: root.glyph
            font.family: Theme.iconFont
            font.pixelSize: 16
            color: root.active ? Theme.accent : Theme.textSecondary
        }
        Text {
            Layout.fillWidth: true
            text: root.title
            color: root.active ? Theme.textPrimary : Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeNormal
            font.bold: root.active
            elide: Text.ElideRight
        }
        Rectangle {
            visible: root.badgeCount > 0
            Layout.preferredWidth: Math.max(20, cnt.implicitWidth + 10)
            Layout.preferredHeight: 20
            radius: 10
            color: Theme.accent
            Text {
                id: cnt
                anchors.centerIn: parent
                text: root.badgeCount
                color: Theme.onAccent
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
