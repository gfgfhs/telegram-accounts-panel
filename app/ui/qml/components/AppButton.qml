import ThemeModule 1.0
import QtQuick
import QtQuick.Controls

Button {
    id: root
    property string buttonType: "primary"  // primary, secondary, danger, success, ghost

    readonly property bool filled: buttonType !== "secondary" && buttonType !== "ghost"
    readonly property color baseColor: {
        switch (buttonType) {
        case "secondary": return Theme.surfaceHover
        case "danger": return Theme.error
        case "success": return Theme.success
        case "ghost": return "transparent"
        default: return Theme.accent
        }
    }

    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSizeNormal
    leftPadding: 16
    rightPadding: 16
    topPadding: 9
    bottomPadding: 9
    hoverEnabled: true

    scale: down ? 0.97 : 1.0
    Behavior on scale { NumberAnimation { duration: 90 } }

    HoverHandler { cursorShape: Qt.PointingHandCursor }

    background: Rectangle {
        implicitHeight: 38
        radius: Theme.radiusMedium
        border.width: root.filled ? 0 : 1
        border.color: Theme.border
        color: {
            if (!root.enabled)
                return root.filled ? Theme.surfaceActive : Theme.surfaceHover
            if (root.filled)
                return root.down ? Qt.darker(root.baseColor, 1.2)
                                 : (root.hovered ? Qt.lighter(root.baseColor, 1.12) : root.baseColor)
            if (root.buttonType === "ghost")
                return root.hovered ? Theme.surfaceHover : "transparent"
            return root.hovered ? Theme.surfaceActive : Theme.surfaceHover
        }
        Behavior on color { ColorAnimation { duration: Theme.animFast } }
    }

    contentItem: Text {
        text: root.text
        font: root.font
        color: !root.enabled ? Theme.textMuted : (root.filled ? Theme.textOnAccent : Theme.textPrimary)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
