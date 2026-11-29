import ThemeModule 1.0
import QtQuick
import QtQuick.Layouts

RowLayout {
    id: root
    property string title: ""
    property string subtitle: ""
    default property alias actions: actionsRow.data

    Layout.fillWidth: true
    spacing: Theme.spacingMedium

    ColumnLayout {
        spacing: 2
        Text {
            text: root.title
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeHeader
            font.bold: true
        }
        Text {
            visible: root.subtitle !== ""
            text: root.subtitle
            color: Theme.textMuted
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeNormal
        }
    }

    Item { Layout.fillWidth: true }

    RowLayout {
        id: actionsRow
        spacing: Theme.spacingSmall
    }
}
