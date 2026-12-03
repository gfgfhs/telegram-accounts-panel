import ThemeModule 1.0
import QtQuick

Rectangle {
    id: root
    property string text: ""
    property string badgeType: "default"  // default, active, spam, dead, info, warning, success, error

    readonly property color bg: {
        switch (badgeType) {
        case "active": case "success": return Qt.rgba(Theme.success.r, Theme.success.g, Theme.success.b, 0.18)
        case "spam": case "warning": return Qt.rgba(Theme.warning.r, Theme.warning.g, Theme.warning.b, 0.18)
        case "dead": case "error": return Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.18)
        case "info": return Qt.rgba(Theme.info.r, Theme.info.g, Theme.info.b, 0.18)
        default: return Theme.surfaceHover
        }
    }
    readonly property color fg: {
        switch (badgeType) {
        case "active": case "success": return Theme.success
        case "spam": case "warning": return Theme.warning
        case "dead": case "error": return Theme.error
        case "info": return Theme.info
        default: return Theme.textSecondary
        }
    }

    implicitHeight: 24
    implicitWidth: label.implicitWidth + 16
    radius: height / 2
    color: bg
    border.width: 1
    border.color: Qt.rgba(fg.r, fg.g, fg.b, 0.25)

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.fg
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.bold: true
    }
}
