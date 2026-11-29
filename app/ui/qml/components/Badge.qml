import ThemeModule 1.0
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string text: ""
    property string badgeType: "default"  // default, success, warning, error, info, active, spam, dead

    readonly property color tone: {
        switch (badgeType) {
        case "success":
        case "active": return Theme.success
        case "warning":
        case "spam": return Theme.warning
        case "error":
        case "dead": return Theme.error
        case "info": return Theme.info
        default: return Theme.textSecondary
        }
    }

    implicitWidth: row.implicitWidth + 20
    implicitHeight: 24
    radius: height / 2
    color: Qt.rgba(tone.r, tone.g, tone.b, 0.15)
    border.color: Qt.rgba(tone.r, tone.g, tone.b, 0.35)
    border.width: 1

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 6

        Rectangle {
            Layout.preferredWidth: 6
            Layout.preferredHeight: 6
            radius: 3
            color: root.tone
        }
        Text {
            text: root.text
            color: root.tone
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.bold: true
        }
    }
}
