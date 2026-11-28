import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property bool importing: false
    property int progressValue: 0
    property string progressMessage: ""
    property string reportText: ""

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacingMedium

        // Header
        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Импорт аккаунтов"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeHeader
                font.bold: true
            }
            Item { Layout.fillWidth: true }
            AppButton {
                text: "Папка…"
                buttonType: "secondary"
                enabled: !root.importing
                onClicked: appController.pick_import_folder()
            }
            AppButton {
                text: "Архив .zip…"
                buttonType: "secondary"
                enabled: !root.importing
                onClicked: appController.pick_import_archive()
            }
        }

        // Drop zone
        Rectangle {
            id: dropZone
            Layout.fillWidth: true
            Layout.preferredHeight: 200
            radius: Theme.radiusLarge
            color: dropArea.containsDrag ? Theme.surfaceActive : Theme.surface
            border.color: dropArea.containsDrag ? Theme.accent : Theme.border
            border.width: dropArea.containsDrag ? 2 : 1

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Theme.spacingMedium

                Text {
                    text: "📥"
                    font.pixelSize: 42
                    Layout.alignment: Qt.AlignHCenter
                }
                Text {
                    text: dropArea.containsDrag
                          ? "Отпустите для импорта"
                          : "Перетащите папки или .zip сюда"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLarge
                    font.bold: true
                    Layout.alignment: Qt.AlignHCenter
                }
                Text {
                    text: "Поддерживаются tdata, Telethon (.session) и Pyrogram (.session)\nВложенные папки и архивы обходятся рекурсивно"
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    horizontalAlignment: Text.AlignHCenter
                    Layout.alignment: Qt.AlignHCenter
                }
            }

            DropArea {
                id: dropArea
                anchors.fill: parent
                keys: ["text/uri-list"]

                onDropped: function(drop) {
                    if (root.importing)
                        return
                    var paths = []
                    for (var i = 0; i < drop.urls.length; i++) {
                        var url = drop.urls[i].toString()
                        // file:///C:/path -> C:/path  (Windows) or /path (Unix)
                        if (url.startsWith("file:///")) {
                            var path = decodeURIComponent(url.substring(8))
                            // On Windows file:///C:/... becomes C:/... after removing 8 chars? 
                            // Actually: file:///C:/foo -> substring(8) = C:/foo  (correct on Win)
                            // On Unix: file:///home/... -> substring(7) needed; handle both
                            if (Qt.platform.os === "windows") {
                                // already correct after substring(8) for file:///
                            } else {
                                path = decodeURIComponent(url.substring(7))
                            }
                            paths.push(path)
                        }
                    }
                    if (paths.length > 0)
                        appController.start_import(paths)
                }
            }
        }

        // Progress card
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: progressCol.implicitHeight + 24
            radius: Theme.radiusMedium
            color: Theme.surface
            border.color: Theme.border
            border.width: 1
            visible: root.importing || root.progressMessage !== ""

            ColumnLayout {
                id: progressCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: root.importing ? "Импорт идёт…" : "Последний импорт"
                        color: Theme.textPrimary
                        font.bold: true
                        font.pixelSize: Theme.fontSizeNormal
                        Layout.fillWidth: true
                    }
                    Badge {
                        text: root.importing ? "running" : "done"
                        badgeType: root.importing ? "info" : "success"
                    }
                }

                ProgressBar {
                    Layout.fillWidth: true
                    from: 0
                    to: 100
                    value: root.progressValue
                    visible: root.importing
                }

                Text {
                    text: root.progressMessage
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontSizeSmall
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }
            }
        }

        // Report area
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.radiusMedium
            color: Theme.surface
            border.color: Theme.border
            border.width: 1
            visible: root.reportText !== ""

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: "Отчёт импорта"
                        color: Theme.textPrimary
                        font.bold: true
                        font.pixelSize: Theme.fontSizeLarge
                        Layout.fillWidth: true
                    }
                    AppButton {
                        text: "Сохранить .txt"
                        buttonType: "secondary"
                        onClicked: appController.save_import_report()
                    }
                }

                ScrollView {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    TextArea {
                        id: reportArea
                        readOnly: true
                        text: root.reportText
                        color: Theme.textPrimary
                        font.family: "Consolas, Cascadia Mono, monospace"
                        font.pixelSize: 13
                        wrapMode: TextEdit.NoWrap
                        background: Rectangle { color: "transparent" }
                        selectByMouse: true
                    }
                }
            }
        }

        // Hint when idle and no report
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.importing && root.reportText === ""

            Text {
                anchors.centerIn: parent
                text: "Выберите папку/архив или перетащите файлы в область выше"
                color: Theme.textMuted
                font.pixelSize: Theme.fontSizeNormal
            }
        }
    }

    // Connections to controller
    Connections {
        target: appController

        function onImportStarted(taskId) {
            root.importing = true
            root.progressValue = 0
            root.progressMessage = "Подготовка…"
            root.reportText = ""
        }

        function onImportProgress(value, message) {
            root.progressValue = value
            root.progressMessage = message
        }

        function onImportFinished(taskId, summary) {
            root.importing = false
            root.progressValue = 100
            root.progressMessage = "Готово"
            root.reportText = summary
        }
    }
}
