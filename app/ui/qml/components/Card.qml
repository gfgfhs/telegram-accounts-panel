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
    border.color: Theme.border
    border.width: 1

    // Soft shadow simulation via layered rectangles is limited in QML;
    // for production a DropShadow effect can be added later.
    layer.enabled: elevated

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
