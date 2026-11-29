import ThemeModule 1.0
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string glyph: "\uE716"
    property string title: ""
    property string subtitle: ""
    default property alias actions: actionsRow.data

    spacing: 10

    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        Layout.preferredWidth: 72
        Layout.preferredHeight: 72
        radius: 36
        color: Theme.surfaceHover
        Text {
            anchors.centerIn: parent
            text: root.glyph
            font.family: Theme.iconFont
            font.pixelSize: 30
            color: Theme.textMuted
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
        Layout.maximumWidth: 380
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
        Layout.topMargin: 6
        spacing: Theme.spacingSmall
    }
}
