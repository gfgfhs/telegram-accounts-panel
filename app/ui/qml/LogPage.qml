import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    property string levelFilter: ""
    readonly property int maxRecords: 1000

    function levelColor(level) {
        if (level === "ERROR" || level === "CRITICAL") return Theme.error
        if (level === "WARNING") return Theme.warning
        if (level === "INFO") return Theme.info
        return Theme.textMuted
    }

    ListModel { id: logModel }

    Connections {
        target: logEmitter
        function onNewRecord(level, ts, message) {
            logModel.insert(0, { level: level, ts: ts, message: message })
            if (logModel.count > root.maxRecords)
                logModel.remove(root.maxRecords, logModel.count - root.maxRecords)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        PageHeader {
            title: "Журнал"
            subtitle: "Последние события (полный лог - в папке data/logs)"
            AppButton {
                text: "Очистить"
                buttonType: "secondary"
                onClicked: logModel.clear()
            }
        }

        Row {
            spacing: 8
            Repeater {
                model: [
                    { key: "",        label: "Все",       tone: Theme.accent },
                    { key: "INFO",    label: "Info",      tone: Theme.info },
                    { key: "WARNING", label: "Warning",   tone: Theme.warning },
                    { key: "ERROR",   label: "Error",     tone: Theme.error }
                ]
                delegate: FilterChip {
                    required property var modelData
                    text: modelData.label
                    tone: modelData.tone
                    checked: root.levelFilter === modelData.key
                    onClicked: root.levelFilter = modelData.key
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.radiusLarge
            color: Theme.surface
            border.color: Theme.border
            border.width: 1
            clip: true

            ListView {
                id: logList
                anchors.fill: parent
                anchors.margins: 6
                clip: true
                model: logModel
                boundsBehavior: Flickable.StopAtBounds
                ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                delegate: Item {
                    id: line
                    required property string level
                    required property string ts
                    required property string message
                    readonly property bool shown: root.levelFilter === "" || root.levelFilter === level

                    width: logList.width
                    height: shown ? 28 : 0
                    visible: shown

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 12

                        Text {
                            Layout.preferredWidth: 150
                            text: line.ts
                            color: Theme.textMuted
                            font.family: "Consolas"
                            font.pixelSize: 12
                        }
                        Text {
                            Layout.preferredWidth: 70
                            text: line.level
                            color: root.levelColor(line.level)
                            font.family: "Consolas"
                            font.pixelSize: 12
                            font.bold: true
                        }
                        Text {
                            Layout.fillWidth: true
                            text: line.message
                            color: Theme.textPrimary
                            font.family: "Consolas"
                            font.pixelSize: 12
                            elide: Text.ElideRight
                        }
                    }
                }
            }

            EmptyState {
                anchors.centerIn: parent
                visible: logModel.count === 0
                glyph: "\uE8A5"
                title: "Событий пока нет"
            }
        }
    }
}
