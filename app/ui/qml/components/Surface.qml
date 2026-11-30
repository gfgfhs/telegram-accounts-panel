import ThemeModule 1.0
import QtQuick

// Карточка с мягкой тенью. Тень - три полупрозрачных прямоугольника позади (z: -1),
// без QtQuick.Effects, чтобы работало на любой версии Qt 6 и не рендерило оффскрин-текстуры.
Rectangle {
    id: root
    property bool shadow: true

    color: Theme.surface
    radius: Theme.radiusLarge
    border.color: Theme.border
    border.width: 1

    Repeater {
        model: root.shadow ? 3 : 0
        delegate: Rectangle {
            required property int index
            readonly property int grow: (index + 1) * 3
            z: -1
            x: -grow
            y: -grow + 4
            width: root.width + grow * 2
            height: root.height + grow * 2
            radius: root.radius + grow
            color: Qt.rgba(0, 0, 0, 0.10 - index * 0.025)
        }
    }
}
