import ThemeModule 1.0
import QtQuick

Rectangle {
    id: root
    property bool elevated: true

    radius: Theme.radiusLarge
    color: Theme.surface
    border.color: Theme.border
    border.width: 1

    // лёгкий «подъём» карточки
    Rectangle {
        anchors.fill: parent
        anchors.margins: -1
        z: -1
        radius: parent.radius + 1
        color: "transparent"
        border.color: elevated ? Qt.rgba(0, 0, 0, 0.35) : "transparent"
        border.width: elevated ? 1 : 0
        opacity: 0.5
    }
}
