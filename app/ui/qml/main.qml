import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window

ApplicationWindow {
    id: root
    visible: true
    width: 1280
    height: 800
    minimumWidth: 1024
    minimumHeight: 600
    title: "Панель управления Telegram-аккаунтами"
    color: Theme.background

    flags: Qt.Window

    property int currentPage: 0

    RowLayout {
        anchors.fill: parent
        spacing: 0

        Rectangle {
            id: sideMenu
            Layout.preferredWidth: Theme.sideMenuWidth
            Layout.fillHeight: true
            color: Theme.surface

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theme.spacingMedium
                spacing: Theme.spacingSmall

                Text {
                    text: "TG Panel"
                    color: Theme.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeHeader
                    font.bold: true
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: Theme.spacingMedium
                    Layout.bottomMargin: Theme.spacingLarge
                }

                Repeater {
                    model: [
                        { title: "Аккаунты", icon: "👤" },
                        { title: "Импорт", icon: "📥" },
                        { title: "Конвертация", icon: "🔄" },
                        { title: "Проверки", icon: "🔍" },
                        { title: "Рассылка", icon: "✉️" },
                        { title: "Задачи", icon: "📋" },
                        { title: "Журнал", icon: "📜" },
                        { title: "Настройки", icon: "⚙️" }
                    ]

                    delegate: Rectangle {
                        Layout.fillWidth: true
                        height: 44
                        radius: Theme.radiusMedium
                        color: root.currentPage === index
                               ? Theme.surfaceActive
                               : (menuMouse.containsMouse ? Theme.surfaceHover : "transparent")

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theme.spacingMedium
                            anchors.rightMargin: Theme.spacingMedium
                            spacing: Theme.spacingMedium

                            Text {
                                text: modelData.icon
                                font.pixelSize: 18
                            }

                            Text {
                                text: modelData.title
                                color: root.currentPage === index ? Theme.accent : Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeNormal
                                font.bold: root.currentPage === index
                                Layout.fillWidth: true
                            }
                        }

                        MouseArea {
                            id: menuMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.currentPage = index
                        }
                    }
                }

                Item { Layout.fillHeight: true }

                Text {
                    text: "v1.0.0-dev"
                    color: Theme.textMuted
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    Layout.alignment: Qt.AlignHCenter
                    Layout.bottomMargin: Theme.spacingSmall
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: Theme.background

            StackLayout {
                id: stack
                anchors.fill: parent
                anchors.margins: Theme.spacingLarge
                currentIndex: root.currentPage

                // Page 0: Accounts
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: Theme.spacingMedium
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Аккаунты"
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeHeader
                                font.bold: true
                            }
                            Item { Layout.fillWidth: true }
                            AppButton {
                                text: "Обновить"
                                buttonType: "secondary"
                                onClicked: appController.reload_accounts()
                            }
                            AppButton {
                                text: "Загрузить 500 тестовых"
                                buttonType: "secondary"
                                onClicked: appController.load_test_accounts()
                            }
                            AppButton {
                                text: "Выбрать все"
                                buttonType: "secondary"
                                onClicked: accountsModel.select_all()
                            }
                            AppButton {
                                text: "Снять выбор"
                                buttonType: "secondary"
                                onClicked: accountsModel.clear_selection()
                            }
                        }
                        ListView {
                            id: accountsList
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            model: accountsModel
                            spacing: 2
                            reuseItems: true
                            delegate: Rectangle {
                                width: accountsList.width
                                height: 40
                                color: selected ? Theme.surfaceActive : (index % 2 === 0 ? Theme.surface : "transparent")
                                radius: 4
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 8
                                    CheckBox {
                                        Layout.preferredWidth: 28
                                        checked: selected
                                        onClicked: accountsModel.set_selected(accountId, checked)
                                    }
                                    Text { text: accountId; Layout.preferredWidth: 60; color: Theme.textSecondary; font.pixelSize: 13; elide: Text.ElideRight }
                                    Text { text: phone; Layout.preferredWidth: 130; color: Theme.textPrimary; font.pixelSize: 13; elide: Text.ElideRight }
                                    Text { text: username || "—"; Layout.preferredWidth: 120; color: Theme.textSecondary; font.pixelSize: 13; elide: Text.ElideRight }
                                    Text { text: name; Layout.fillWidth: true; color: Theme.textPrimary; font.pixelSize: 13; elide: Text.ElideRight }
                                    Text { text: format; Layout.preferredWidth: 90; color: Theme.textSecondary; font.pixelSize: 12 }
                                    Badge {
                                        text: status
                                        badgeType: status === "active" ? "active" : status === "spamblock" ? "spam" : (status === "dead" || status === "frozen") ? "dead" : status === "need_2fa" ? "warning" : "default"
                                        Layout.preferredWidth: 110
                                    }
                                    Text { text: group || "—"; Layout.preferredWidth: 100; color: Theme.textSecondary; font.pixelSize: 12; elide: Text.ElideRight }
                                }
                            }
                            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                        }
                        Text {
                            text: "Записей: " + accountsModel.count()
                            color: Theme.textMuted
                            font.pixelSize: Theme.fontSizeSmall
                        }
                    }
                }

                // Page 1: Import
                ImportPage { }

                PagePlaceholder { title: "Конвертация"; description: "Конвертация сессий между tdata, Telethon и Pyrogram." }
                PagePlaceholder { title: "Проверки"; description: "Проверка работоспособности, спамблока и статусов аккаунтов." }
                PagePlaceholder { title: "Рассылка"; description: "Массовая и одиночная рассылка сообщений." }

                // Page 5: Tasks
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: Theme.spacingMedium
                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: "Задачи"
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeHeader
                                font.bold: true
                            }
                            Item { Layout.fillWidth: true }
                            AppButton {
                                text: "Демо-задача"
                                buttonType: "primary"
                                onClicked: appController.start_demo_task()
                            }
                            AppButton {
                                text: "Тест async (5 с)"
                                buttonType: "secondary"
                                onClicked: asyncBridge.start_test_task()
                            }
                        }
                        ListView {
                            id: tasksList
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            spacing: 6
                            model: ListModel { id: tasksModel }
                            delegate: Rectangle {
                                width: tasksList.width
                                height: 72
                                color: Theme.surface
                                radius: Theme.radiusMedium
                                border.color: Theme.border
                                border.width: 1
                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 4
                                    RowLayout {
                                        Text { text: model.name; color: Theme.textPrimary; font.bold: true; font.pixelSize: 14; Layout.fillWidth: true }
                                        Badge {
                                            text: model.status
                                            badgeType: model.status === "completed" ? "success" : model.status === "failed" ? "error" : model.status === "running" ? "info" : "default"
                                        }
                                        AppButton {
                                            text: "Отмена"
                                            buttonType: "danger"
                                            visible: model.status === "running" || model.status === "pending"
                                            onClicked: appController.cancel_task(model.taskId)
                                        }
                                    }
                                    ProgressBar { Layout.fillWidth: true; from: 0; to: 100; value: model.progress }
                                    Text { text: model.message || ""; color: Theme.textSecondary; font.pixelSize: 12; elide: Text.ElideRight; Layout.fillWidth: true }
                                }
                            }
                        }
                        Connections {
                            target: taskManager
                            function onTaskAdded(taskId) {
                                var t = taskManager.get_task(taskId)
                                if (t) tasksModel.append({ taskId: t.id, name: t.name, status: t.status, progress: t.progress, message: t.message })
                            }
                            function onTaskUpdated(taskId) {
                                var t = taskManager.get_task(taskId)
                                if (!t) return
                                for (var i = 0; i < tasksModel.count; i++) {
                                    if (tasksModel.get(i).taskId === taskId) {
                                        tasksModel.setProperty(i, "status", t.status)
                                        tasksModel.setProperty(i, "progress", t.progress)
                                        tasksModel.setProperty(i, "message", t.message)
                                        break
                                    }
                                }
                            }
                        }
                        Text { id: asyncStatus; text: ""; color: Theme.accent; font.pixelSize: 13 }
                        Connections {
                            target: asyncBridge
                            function onTestTaskProgress(value) { asyncStatus.text = "Async тест: " + value + " %" }
                            function onTestTaskFinished(message) { asyncStatus.text = message }
                        }
                    }
                }

                // Page 6: Log
                Item {
                    ColumnLayout {
                        anchors.fill: parent
                        spacing: Theme.spacingMedium
                        Text {
                            text: "Журнал"
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeHeader
                            font.bold: true
                        }
                        ListView {
                            id: logList
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            model: ListModel { id: logModel }
                            spacing: 2
                            delegate: Rectangle {
                                width: logList.width
                                height: 28
                                color: index % 2 === 0 ? Theme.surface : "transparent"
                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 8
                                    anchors.rightMargin: 8
                                    spacing: 12
                                    Text {
                                        text: model.level
                                        Layout.preferredWidth: 70
                                        color: model.level === "ERROR" ? Theme.error : model.level === "WARNING" ? Theme.warning : model.level === "INFO" ? Theme.info : Theme.textMuted
                                        font.pixelSize: 12
                                        font.bold: true
                                    }
                                    Text { text: model.ts; Layout.preferredWidth: 150; color: Theme.textMuted; font.pixelSize: 12 }
                                    Text { text: model.message; Layout.fillWidth: true; color: Theme.textPrimary; font.pixelSize: 12; elide: Text.ElideRight }
                                }
                            }
                            ScrollBar.vertical: ScrollBar { }
                        }
                        Connections {
                            target: logEmitter
                            function onNewRecord(level, ts, message) {
                                logModel.insert(0, { level: level, ts: ts, message: message })
                                if (logModel.count > 500) logModel.remove(500)
                            }
                        }
                    }
                }

                PagePlaceholder { title: "Настройки"; description: "Параметры хранилища, лимиты подключений и пути." }
            }
        }
    }
}
