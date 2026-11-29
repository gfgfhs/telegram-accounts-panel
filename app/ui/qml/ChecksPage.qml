import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property bool running: false
    property bool checkSpam: true
    property int progressValue: 0
    property string progressMessage: ""
    property string reportText: ""
    property string errorText: ""
    property string currentTask: ""
    property var stats: ({})

    // сегменты распределения статусов (ключи = нормализованные статусы модели)
    readonly property var segments: [
        { key: "active",    label: "Активны",        tone: Theme.success },
        { key: "spamblock", label: "Спамблок",       tone: Theme.warning },
        { key: "dead",      label: "Слетели",        tone: Theme.error },
        { key: "frozen",    label: "Заморожены / бан", tone: Qt.darker(Theme.error, 1.5) },
        { key: "need_2fa",  label: "Нужен 2FA",      tone: Theme.info },
        { key: "unchecked", label: "Не проверялись", tone: Theme.textMuted }
    ]

    function parseReport(text) {
        var map = { "Всего": "total", "Активны": "active", "Слетели": "dead", "Спамблок": "spam",
                    "Заморожены": "frozen", "Забанены": "banned", "Нужен 2FA": "need2fa", "Ошибки": "errors" }
        var res = {}
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var m = lines[i].match(/^([^:]+):\s+(\d+)\s*$/)
            if (m && map[m[1].trim()] !== undefined)
                res[map[m[1].trim()]] = parseInt(m[2])
        }
        return res
    }

    function stat(k) { return root.stats[k] !== undefined ? root.stats[k] : 0 }

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        PageHeader {
            title: "Проверки"
            subtitle: "Работоспособность, спамблок, номер и расширенный статус аккаунтов"
            AppButton {
                text: "Проверить выбранные (" + accountsModel.selectedCount + ")"
                buttonType: "secondary"
                enabled: !root.running && accountsModel.selectedCount > 0
                onClicked: appController.start_check_selected(root.checkSpam)
            }
            AppButton {
                text: "Проверить все"
                enabled: !root.running && accountsModel.total > 0
                onClicked: appController.start_check_all(root.checkSpam)
            }
        }

        AppSwitch {
            text: "Спрашивать @SpamBot (дольше, но находит спамблок)"
            checked: root.checkSpam
            onToggled: root.checkSpam = checked
        }

        // ---- Распределение статусов в базе (обновляется сразу после проверки) ----
        Surface {
            Layout.fillWidth: true
            Layout.preferredHeight: distCol.implicitHeight + 36

            ColumnLayout {
                id: distCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 18
                spacing: 14

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "Состояние базы"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLarge
                        font.bold: true
                    }
                    Text {
                        text: "Всего аккаунтов: " + accountsModel.total
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeNormal
                    }
                }

                Item {
                    id: bar
                    Layout.fillWidth: true
                    Layout.preferredHeight: 12
                    clip: true

                    Rectangle { anchors.fill: parent; color: Theme.surfaceHover; radius: 3 }
                    Row {
                        anchors.fill: parent
                        Repeater {
                            model: root.segments
                            delegate: Rectangle {
                                required property var modelData
                                height: bar.height
                                color: modelData.tone
                                width: accountsModel.total > 0
                                       ? bar.width * (accountsModel.statusCounts[modelData.key] || 0) / accountsModel.total
                                       : 0
                                Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                            }
                        }
                    }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 22
                    Repeater {
                        model: root.segments
                        delegate: Row {
                            required property var modelData
                            spacing: 8
                            Rectangle {
                                width: 10; height: 10; radius: 5
                                color: modelData.tone
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: modelData.label
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeNormal
                            }
                            Text {
                                text: accountsModel.statusCounts[modelData.key] || 0
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeNormal
                                font.bold: true
                            }
                        }
                    }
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
                        text: "Проверка идёт…"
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

        // ---- Ошибка / отмена ----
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

        // ---- Сводка последней проверки ----
        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            visible: !root.running && root.reportText !== ""

            StatCard { label: "Проверено";    value: root.stat("total");   tone: Theme.textPrimary }
            StatCard { label: "Активны";      value: root.stat("active");  tone: Theme.success }
            StatCard { label: "Спамблок";     value: root.stat("spam");    tone: Theme.warning }
            StatCard { label: "Слетели";      value: root.stat("dead");    tone: Theme.error }
            StatCard { label: "Заморож./бан";  value: root.stat("frozen") + root.stat("banned"); tone: Theme.error }
            StatCard { label: "Нужен 2FA";     value: root.stat("need2fa"); tone: Theme.info }
            StatCard { label: "Ошибки";       value: root.stat("errors");  tone: Theme.warning }
        }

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
                        text: "Подробный отчёт"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLarge
                        font.bold: true
                    }
                    AppButton {
                        text: "Сохранить .txt"
                        buttonType: "secondary"
                        onClicked: appController.save_check_report()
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

        function onCheckStarted(taskId) {
            root.currentTask = taskId
            root.running = true
            root.progressValue = 0
            root.progressMessage = "Подготовка…"
            root.reportText = ""
            root.errorText = ""
            root.stats = ({})
        }

        function onCheckProgress(value, message) {
            root.progressValue = value
            root.progressMessage = message
        }

        function onCheckFinished(taskId, summary) {
            root.running = false
            var t = taskManager.get_task(taskId)
            var st = t ? t.status : "completed"
            if (st === "failed")
                root.errorText = "Проверка завершилась с ошибкой: " + (t.error || "причина неизвестна")
            else if (st === "cancelled")
                root.errorText = "Проверка отменена. Результаты уже проверенных аккаунтов сохранены в базе."
            root.reportText = summary
            if (summary !== "")
                root.stats = root.parseReport(summary)
        }
    }
}
