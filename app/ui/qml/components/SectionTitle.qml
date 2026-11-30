import ThemeModule 1.0
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string title: ""
    property string hint: ""
    spacing: 2
    Layout.fillWidth: true

    Text {
        text: root.title
        color: Theme.textPrimary
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeLarge
        font.bold: true
    }
    Text {
        Layout.fillWidth: true
        visible: root.hint !== ""
        text: root.hint
        color: Theme.textMuted
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeSmall + 1
        wrapMode: Text.WordWrap
    }
}
