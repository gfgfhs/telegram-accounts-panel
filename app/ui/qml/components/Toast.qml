import ThemeModule 1.0
import QtQuick

Rectangle {
    id: root
    property string text: ""
    property string kind: "info"   // info | success | error
    readonly property color tone: kind === "error" ? Theme.error
                                  : (kind === "success" ? Theme.success : Theme.accent)

    function show(message, k) {
        text = message
        kind = k || "info"
        opacity = 1
        hideTimer.restart()
    }

    opacity: 0
    visible: opacity > 0.01
    width: Math.min(460, label.implicitWidth + 56)
    height: label.implicitHeight + 24
    radius: Theme.radiusMedium
    color: Theme.surfaceActive
    border.color: tone
    border.width: 1
    Behavior on opacity { NumberAnimation { duration: 180 } }

    Rectangle {
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: parent.height - 16
        radius: 2
        color: root.tone
    }

    Text {
        id: label
        x: 24
        width: parent.width - 36
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        wrapMode: Text.Wrap
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeNormal
    }

    Timer {
        id: hideTimer
        interval: 4000
        onTriggered: root.opacity = 0
    }
}
