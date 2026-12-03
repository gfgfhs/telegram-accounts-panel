import ThemeModule 1.0
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string glyph: "\uE716"
    property string title: ""
    property string subtitle: ""
    default property alias actions: actionsRow.data

    spacing: 12

    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: 80
        Layout.preferredHeight: 80
        radius: 40
        color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.10)
        border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.22)
        border.width: 1
        Text {
            anchors.centerIn: parent
            text: root.glyph
            font.family: Theme.iconFont
            font.pixelSize: 32
            color: Theme.accent
        }
    }
    Text {
        Layout.alignment: Qt.AlignHCenter
        text: root.title
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
        font.bold: true
    }
    Text {
        Layout.alignment: Qt.AlignHCenter
        Layout.maximumWidth: 400
        visible: root.subtitle !== ""
        text: root.subtitle
        color: Theme.textSecondary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeNormal
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.WordWrap
    }
    RowLayout {
        id: actionsRow
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 8
        spacing: Theme.spacingSmall
    }
}
