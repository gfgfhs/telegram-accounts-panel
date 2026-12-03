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
    width: Math.min(480, label.implicitWidth + 60)
    height: label.implicitHeight + 28
    radius: Theme.radiusMedium
    color: Theme.surface
    border.color: Qt.rgba(tone.r, tone.g, tone.b, 0.45)
    border.width: 1
    Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }

    // мягкая тень
    Rectangle {
        z: -1
        anchors.fill: parent
        anchors.margins: -3
        anchors.topMargin: 0
        radius: parent.radius + 2
        color: Qt.rgba(0, 0, 0, 0.35)
    }

    Rectangle {
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 4
        height: parent.height - 18
        radius: 2
        color: root.tone
    }

    Text {
        id: label
        x: 26
        width: parent.width - 40
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        wrapMode: Text.Wrap
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeNormal
    }

    Timer {
        id: hideTimer
        interval: 4200
        onTriggered: root.opacity = 0
    }
}
