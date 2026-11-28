import ThemeModule 1.0
import QtQuick

Rectangle {
    id: root
    property string text: ""
    property string badgeType: "default"  // default, success, warning, error, info, active, spam, dead

    implicitWidth: label.implicitWidth + 16
    implicitHeight: 22
    radius: height / 2

    color: {
        switch (badgeType) {
        case "success":
        case "active": return Theme.success
        case "warning":
        case "spam": return Theme.warning
        case "error":
        case "dead": return Theme.error
        case "info": return Theme.info
        default: return Theme.surfaceActive
        }
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: {
            if (["success", "active", "warning", "spam", "error", "dead", "info"].indexOf(root.badgeType) >= 0)
                return "#1e1e2e"
            return Theme.textPrimary
        }
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall
        font.bold: true
    }
}
