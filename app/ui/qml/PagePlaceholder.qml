import ThemeModule 1.0
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property string title: ""
    property string description: ""

    ColumnLayout {
        anchors.centerIn: parent
        spacing: Theme.spacingMedium

        Text {
            text: root.title
            color: Theme.textPrimary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeHeader
            font.bold: true
            Layout.alignment: Qt.AlignHCenter
        }

        Text {
            text: root.description
            color: Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeNormal
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
            Layout.preferredWidth: 480
            Layout.alignment: Qt.AlignHCenter
        }

        Rectangle {
            Layout.preferredWidth: 120
            Layout.preferredHeight: 4
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: Theme.spacingLarge
            radius: 2
            color: Theme.accent
            opacity: 0.6
        }
    }
}
