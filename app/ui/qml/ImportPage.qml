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
    property string errorText: ""
    property string currentTask: ""
    property var stats: ({ found: 0, added: 0, dups: 0, broken: 0, pass: 0 })

    // file:///C:/x -> C:/x ; file:///home/x -> /home/x ; file://srv/share/x -> //srv/share/x
    function urlToPath(u) {
        var s = u.toString()
        try {
            if (s.indexOf("file:///") === 0) {
                s = decodeURIComponent(s.substring(8))
                return /^[A-Za-z]:/.test(s) ? s : "/" + s
            }
            if (s.indexOf("file://") === 0)
                return "//" + decodeURIComponent(s.substring(7))
        } catch (e) {
            return ""
        }
        return ""
    }

    // Разбор строк вида "Найдено:        12" из текста отчёта
    function parseReport(text) {
        var res = { found: 0, added: 0, dups: 0, broken: 0, pass: 0 }
        var map = { "Найдено": "found", "Добавлено": "added", "Дубли": "dups",
                    "Битые": "broken", "Нужен пароль": "pass" }
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var m = lines[i].match(/^([^:]+):\s+(\d+)\s*$/)
            if (m && map[m[1].trim()] !== undefined)
                res[map[m[1].trim()]] = parseInt(m[2])
        }
        return res
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        PageHeader {
            title: "Импорт аккаунтов"
            subtitle: "tdata, Telethon и Pyrogram - формат определяется по содержимому"
            AppButton {
                text: "Выбрать папку"
                buttonType: "secondary"
                enabled: !root.importing
                onClicked: appController.pick_import_folder()
            }
            AppButton {
                text: "Выбрать .zip"
                buttonType: "secondary"
                enabled: !root.importing
                onClicked: appController.pick_import_archive()
            }
        }

        // ---- Зона перетаскивания ----
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 180
            radius: Theme.radiusLarge
            color: dropArea.containsDrag ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.12)
                                         : Theme.surface
            border.color: dropArea.containsDrag ? Theme.accent : Theme.border
            border.width: dropArea.containsDrag ? 2 : 1
            opacity: root.importing ? 0.5 : 1
            Behavior on color { ColorAnimation { duration: Theme.animFast } }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 8
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "\uE896"
                    font.family: Theme.iconFont
                    font.pixelSize: 34
                    color: dropArea.containsDrag ? Theme.accent : Theme.textMuted
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: dropArea.containsDrag ? "Отпустите для импорта" : "Перетащите папки или .zip сюда"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeLarge
                    font.bold: true
                }
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Вложенные папки и архивы обходятся рекурсивно, исходные файлы не меняются"
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall + 1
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
                        var p = root.urlToPath(drop.urls[i])
                        if (p !== "")
                            paths.push(p)
                    }
                    if (paths.length > 0)
                        appController.start_import(paths)
                }
            }
        }

        // ---- Прогресс ----
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: progressCol.implicitHeight + 28
            radius: Theme.radiusLarge
            color: Theme.surface
            border.color: Theme.border
            border.width: 1
            visible: root.importing

            ColumnLayout {
                id: progressCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "Импорт выполняется…"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeNormal
                        font.bold: true
                    }
                    AppButton {
                        text: "Отмена"
                        buttonType: "danger"
                        onClicked: appController.cancel_task(root.currentTask)
                    }
                }
                AppProgress {
                    Layout.fillWidth: true
                    value: root.progressValue
                    indeterminate: root.progressValue === 0
                }
                Text {
                    Layout.fillWidth: true
                    text: root.progressMessage
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall + 1
                    elide: Text.ElideRight
                }
            }
        }

        // ---- Ошибка ----
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: errLabel.implicitHeight + 24
            visible: root.errorText !== ""
            radius: Theme.radiusMedium
            color: Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.12)
            border.color: Theme.error
            border.width: 1
            Text {
                id: errLabel
                anchors.fill: parent
                anchors.margins: 12
                text: root.errorText
                color: Theme.error
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeNormal
                wrapMode: Text.WordWrap
            }
        }

        // ---- Итоги ----
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            visible: !root.importing && root.reportText !== ""

            Repeater {
                model: [
                    { key: "found",  label: "Найдено",      tone: Theme.textPrimary },
                    { key: "added",  label: "Добавлено",    tone: Theme.success },
                    { key: "dups",   label: "Дубли",        tone: Theme.warning },
                    { key: "broken", label: "Битые",        tone: Theme.error },
                    { key: "pass",   label: "Нужен пароль", tone: Theme.info }
                ]
                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredWidth: 100
                    Layout.preferredHeight: 76
                    radius: Theme.radiusLarge
                    color: Theme.surface
                    border.color: Theme.border
                    border.width: 1
                    Column {
                        anchors.centerIn: parent
                        spacing: 2
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: root.stats[modelData.key]
                            color: modelData.tone
                            font.family: Theme.fontFamily
                            font.pixelSize: 26
                            font.bold: true
                        }
                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: modelData.label
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall
                        }
                    }
                }
            }
        }

        // ---- Подробный отчёт ----
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.radiusLarge
            color: Theme.surface
            border.color: Theme.border
            border.width: 1
            visible: !root.importing && root.reportText !== ""

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "Подробный отчёт"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLarge
                        font.bold: true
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
                        readOnly: true
                        selectByMouse: true
                        text: root.reportText
                        color: Theme.textPrimary
                        font.family: "Consolas"
                        font.pixelSize: 13
                        wrapMode: TextEdit.NoWrap
                        background: Rectangle { color: "transparent" }
                    }
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.importing && root.reportText === "" && root.errorText === ""
            EmptyState {
                anchors.centerIn: parent
                glyph: "\uE896"
                title: "Готово к импорту"
                subtitle: "Выберите папку или .zip, либо перетащите их в область выше"
            }
        }

        Item { Layout.fillHeight: true; visible: root.importing || root.errorText !== "" }
    }

    Connections {
        target: appController

        function onImportStarted(taskId) {
            root.currentTask = taskId
            root.importing = true
            root.progressValue = 0
            root.progressMessage = "Подготовка…"
            root.reportText = ""
            root.errorText = ""
            root.stats = { found: 0, added: 0, dups: 0, broken: 0, pass: 0 }
        }

        function onImportProgress(value, message) {
            root.progressValue = value
            root.progressMessage = message
        }

        function onImportFinished(taskId, summary) {
            root.importing = false
            root.progressValue = 100
            var t = taskManager.get_task(taskId)
            var st = t ? t.status : "completed"
            if (st === "failed")
                root.errorText = "Импорт завершился с ошибкой: " + (t.error || "причина неизвестна")
            else if (st === "cancelled")
                root.errorText = "Импорт отменён. Уже добавленные аккаунты сохранены."
            root.reportText = summary
            if (summary !== "")
                root.stats = root.parseReport(summary)
        }
    }
}
