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
    font.bold: filled
    leftPadding: 18
    rightPadding: 18
    topPadding: 10
    bottomPadding: 10
    hoverEnabled: true

    scale: down ? 0.96 : 1.0
    Behavior on scale { NumberAnimation { duration: 80; easing.type: Easing.OutCubic } }

    HoverHandler { cursorShape: Qt.PointingHandCursor }

    background: Rectangle {
        implicitHeight: 40
        radius: Theme.radiusMedium
        border.width: root.filled ? 0 : 1
        border.color: root.buttonType === "ghost"
                      ? (root.hovered ? Theme.border : "transparent")
                      : Theme.border

        color: {
            if (!root.enabled)
                return root.filled ? Theme.surfaceActive : Theme.surfaceHover
            if (root.filled)
                return root.down ? Qt.darker(root.baseColor, 1.18)
                                 : (root.hovered ? Qt.lighter(root.baseColor, 1.1) : root.baseColor)
            if (root.buttonType === "ghost")
                return root.hovered ? Theme.surfaceHover : "transparent"
            return root.hovered ? Theme.surfaceActive : Theme.surfaceHover
        }

        Behavior on color { ColorAnimation { duration: Theme.animFast } }

        // мягкая тень у primary
        layer.enabled: root.filled && root.enabled && root.buttonType === "primary"
        layer.effect: null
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
