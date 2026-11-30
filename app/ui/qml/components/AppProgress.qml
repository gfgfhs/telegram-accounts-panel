import ThemeModule 1.0
import QtQuick

Rectangle {
    id: root
    property real value: 0              // 0..100
    property bool indeterminate: false

    implicitHeight: 8
    radius: height / 2
    color: Theme.surfaceHover
    clip: true

    Rectangle {
        visible: !root.indeterminate
        height: root.height
        radius: height / 2
        color: Theme.accent
        width: root.width * Math.max(0, Math.min(100, root.value)) / 100
        Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
    }

    Rectangle {
        id: bar
        visible: root.indeterminate
        width: root.width * 0.3
        height: root.height
        radius: height / 2
        color: Theme.accent

        SequentialAnimation on x {
            running: root.indeterminate && root.visible
            loops: Animation.Infinite
            NumberAnimation { from: -bar.width; to: root.width; duration: 1100; easing.type: Easing.InOutQuad }
        }
    }
}
