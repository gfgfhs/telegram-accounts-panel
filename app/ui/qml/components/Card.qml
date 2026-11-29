import ThemeModule 1.0
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property alias content: contentItem.data
    property string title: ""
    property bool elevated: true

    color: Theme.surface
    radius: Theme.radiusLarge
    border.color: elevated ? Theme.border : "transparent"
    border.width: 1

    // Раньше здесь стояло layer.enabled: elevated - оно рендерило каждую карточку
    // в отдельную текстуру без какого-либо визуального эффекта (только лишняя нагрузка).

    ColumnLayout {
        id: contentItem
        anchors.fill: parent
        anchors.margins: Theme.spacingMedium
        spacing: Theme.spacingSmall

        Text {
            visible: root.title !== ""
            text: root.title
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeLarge
            font.bold: true
            Layout.fillWidth: true
        }
    }
}
