import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    signal navigate(int page)

    property string target: "telethon"
    property bool verify: false
    property string outDir: appController.convert_output_dir()

    property bool running: false
    property int progressValue: 0
    property string progressMessage: ""
    property string reportText: ""
    property string errorText: ""
    property string currentTask: ""

    readonly property var formats: [
        { key: "tdata",    label: "tdata" },
        { key: "telethon", label: "Telethon (.session)" },
        { key: "pyrogram", label: "Pyrogram (.session)" }
    ]

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        PageHeader {
            title: "Конвертация сессий"
            subtitle: "tdata ↔ Telethon ↔ Pyrogram. Исходные данные не удаляются и не меняются"
            AppButton {
                text: "Конвертировать (" + accountsModel.selectedCount + ")"
                enabled: !root.running && accountsModel.selectedCount > 0
                onClicked: appController.start_convert(root.target, root.verify)
            }
        }

        Surface {
            Layout.fillWidth: true
            Layout.preferredHeight: paramCol.implicitHeight + 36

            ColumnLayout {
                id: paramCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 18
                spacing: 18

                // Выбранные аккаунты
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12
                    ColumnLayout {
                        spacing: 2
                        FieldLabel { text: "Аккаунты для конвертации" }
                        Text {
                            text: accountsModel.selectedCount > 0
                                  ? "Выбрано: " + accountsModel.selectedCount
                                  : "Ничего не выбрано"
                            color: accountsModel.selectedCount > 0 ? Theme.textPrimary : Theme.warning
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeLarge
                            font.bold: true
                        }
                    }
                    Item { Layout.fillWidth: true }
                    AppButton {
                        text: "Выбрать в списке"
                        buttonType: "secondary"
                        onClicked: root.navigate(0)
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

                // Целевой формат
                ColumnLayout {
                    spacing: 8
                    FieldLabel { text: "Целевой формат" }
                    Segmented {
                        options: root.formats
                        current: root.target
                        onPicked: function(key) { root.target = key }
                    }
                }

                // Папка вывода
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    FieldLabel { text: "Папка вывода (для каждого аккаунта — отдельный файл или папка)" }
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 38
                            radius: Theme.radiusMedium
                            color: Theme.background
                            border.color: Theme.border
                            border.width: 1
                            Text {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                verticalAlignment: Text.AlignVCenter
                                text: root.outDir
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeNormal
                                elide: Text.ElideMiddle
                            }
                        }
                        AppButton {
                            text: "Изменить…"
                            buttonType: "secondary"
                            enabled: !root.running
                            onClicked: appController.pick_convert_output_dir()
                        }
                    }
                }

                AppSwitch {
                    text: "Проверить сессию после конвертации (подключиться и получить профиль)"
                    checked: root.verify
                    onToggled: root.verify = checked
                }
            }
        }

        // ---- Прогресс ----
        Surface {
            Layout.fillWidth: true
            Layout.preferredHeight: progCol.implicitHeight + 32
            visible: root.running

            ColumnLayout {
                id: progCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 16
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "Конвертация идёт…"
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

        // ---- Отчёт ----
        Surface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.running && root.reportText !== ""

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "Отчёт конвертации"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLarge
                        font.bold: true
                    }
                    AppButton {
                        text: "Сохранить .txt"
                        buttonType: "secondary"
                        onClicked: appController.save_convert_report()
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

        Item { Layout.fillHeight: true; visible: root.running || root.reportText === "" }
    }

    Connections {
        target: appController

        function onSettingsLoaded(maxTasks, maxChecks, pause, mailMin, mailMax, rotate, tgPath, convertDir) {
            if (convertDir !== "") root.outDir = convertDir
        }

        function onConvertStarted(taskId) {
            root.currentTask = taskId
            root.running = true
            root.progressValue = 0
            root.progressMessage = "Подготовка…"
            root.reportText = ""
            root.errorText = ""
        }

        function onConvertProgress(value, message) {
            root.progressValue = value
            root.progressMessage = message
        }

        function onConvertFinished(taskId, summary) {
            root.running = false
            var t = taskManager.get_task(taskId)
            var st = t ? t.status : "completed"
            if (st === "failed")
                root.errorText = "Конвертация завершилась с ошибкой: " + (t.error || "причина неизвестна")
            else if (st === "cancelled")
                root.errorText = "Конвертация отменена."
            root.reportText = summary
        }
    }
}
