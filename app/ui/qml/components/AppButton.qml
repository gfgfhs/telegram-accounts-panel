import QtQuick
import QtQuick.Controls

Button {
    id: root
    property string buttonType: "primary"  // primary, secondary, danger, success

    // Theme is resolved from the application import path / singleton
    font.family: "Segoe UI"
    font.pixelSize: 14
    padding: 10
    leftPadding: 16
    rightPadding: 16

    background: Rectangle {
        implicitHeight: 36
        radius: 10
        color: {
            if (!root.enabled) return "#585b70"
            if (root.down) return Qt.darker(accentColor(), 1.2)
            if (root.hovered) return Qt.lighter(accentColor(), 1.1)
            return accentColor()
        }

        function accentColor() {
            switch (root.buttonType) {
            case "secondary": return "#45475a"
            case "danger": return "#f38ba8"
            case "success": return "#a6e3a1"
            default: return "#89b4fa"
            }
        }
    }

    contentItem: Text {
        text: root.text
        font: root.font
        color: root.buttonType === "secondary" ? "#cdd6f4" : "#1e1e2e"
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        opacity: root.enabled ? 1.0 : 0.5
    }

    hoverEnabled: true
}
