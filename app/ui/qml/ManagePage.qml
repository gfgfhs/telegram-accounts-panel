import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property bool busy: false
    property bool confirmTerminate: false
    readonly property int sel: accountsModel.selectedCount
    readonly property bool single: sel === 1

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        PageHeader {
            title: "Управление аккаунтами"
            subtitle: "Группы, теги, профиль, сессии, коды входа"
            Badge {
                text: "Выбрано: " + root.sel
                badgeType: root.sel > 0 ? "info" : "default"
            }
        }

        AppProgress {
            Layout.fillWidth: true
            visible: root.busy
            indeterminate: true
        }

        EmptyState {
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 60
            visible: root.sel === 0
            glyph: "\uE70F"
            title: "Аккаунты не выбраны"
            subtitle: "Отметьте в списке один или несколько аккаунтов. Действия с одним аккаунтом (сессии, коды, вход) доступны при выборе ровно одного"
        }

        ScrollView {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.sel > 0
            clip: true
            contentWidth: availableWidth
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            ColumnLayout {
                width: scroll.availableWidth
                spacing: 16

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16

                    // ---- Группа и теги ----
                    Surface {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredHeight: gCol.implicitHeight + 36

                        ColumnLayout {
                            id: gCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 18
                            spacing: 12

                            SectionTitle { title: "Группа и теги"; hint: "Применяется ко всем выбранным аккаунтам" }

                            FieldLabel { text: "Группа" }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                AppField { id: groupField; Layout.fillWidth: true; placeholderText: "Например: Основная" }
                                AppButton {
                                    text: "Назначить"
                                    enabled: !root.busy
                                    onClicked: appController.set_group_selected(groupField.text.trim())
                                }
                            }

                            FieldLabel { text: "Теги (через запятую)" }
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                AppField { id: tagsField; Layout.fillWidth: true; placeholderText: "например: новые, рус" }
                                AppButton {
                                    text: "Добавить"
                                    enabled: !root.busy && tagsField.text.trim() !== ""
                                    onClicked: appController.add_tags_selected(tagsField.text.trim())
                                }
                            }
                        }
                    }

                    // ---- Профиль ----
                    Surface {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredHeight: pCol.implicitHeight + 36

                        ColumnLayout {
                            id: pCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 18
                            spacing: 12

                            SectionTitle { title: "Профиль"; hint: "Пустые поля не меняются. Операция идёт в фоне через очередь, см. «Задачи»" }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    FieldLabel { text: "Имя" }
                                    AppField { id: firstField; Layout.fillWidth: true }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    FieldLabel { text: "Фамилия" }
                                    AppField { id: lastField; Layout.fillWidth: true }
                                }
                            }
                            FieldLabel { text: "О себе (bio)" }
                            AppField { id: aboutField; Layout.fillWidth: true }

                            AppButton {
                                Layout.alignment: Qt.AlignRight
                                text: "Применить к выбранным (" + root.sel + ")"
                                enabled: !root.busy && (firstField.text.trim() !== "" || lastField.text.trim() !== "" || aboutField.text.trim() !== "")
                                onClicked: appController.update_profile_selected(firstField.text, lastField.text, aboutField.text)
                            }
                        }
                    }
                }

                // ---- Один аккаунт ----
                Surface {
                    Layout.fillWidth: true
                    Layout.preferredHeight: sCol.implicitHeight + 36
                    opacity: root.single ? 1 : 0.55

                    ColumnLayout {
                        id: sCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 18
                        spacing: 14

                        RowLayout {
                            Layout.fillWidth: true
                            SectionTitle {
                                title: "Один аккаунт"
                                hint: root.single ? "Заметка, активные сессии, код из чата 777000 и вход через Telegram Portable"
                                      : "Доступно, когда выбран ровно один аккаунт (сейчас выбрано: " + root.sel + ")"
                            }
                        }

                        FieldLabel { text: "Заметка" }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            AppField { id: noteField; Layout.fillWidth: true; enabled: root.single; placeholderText: "Ваша заметка к аккаунту" }
                            AppButton {
                                text: "Сохранить"
                                enabled: root.single && !root.busy
                                onClicked: appController.save_note_first_selected(noteField.text)
                            }
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: 10
                            AppButton {
                                text: "Активные сессии"
                                buttonType: "secondary"
                                enabled: root.single && !root.busy
                                onClicked: appController.list_sessions_first_selected()
                            }
                            AppButton {
                                text: "Показать последний код"
                                buttonType: "secondary"
                                enabled: root.single && !root.busy
                                onClicked: appController.fetch_codes_first_selected()
                            }
                            AppButton {
                                text: "Войти через Telegram Portable"
                                enabled: root.single
                                onClicked: appController.launch_portable_first_selected()
                            }
                            AppButton {
                                text: "Завершить все остальные сессии…"
                                buttonType: "danger"
                                visible: !root.confirmTerminate
                                enabled: root.single && !root.busy
                                onClicked: root.confirmTerminate = true
                            }
                        }

                        // Подтверждение опасного действия
                        Rectangle {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 56
                            visible: root.confirmTerminate
                            radius: Theme.radiusMedium
                            color: Qt.rgba(Theme.error.r, Theme.error.g, Theme.error.b, 0.12)
                            border.color: Theme.error
                            border.width: 1
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 10
                                spacing: 10
                                Text {
                                    Layout.fillWidth: true
                                    text: "Все другие устройства будут разлогинены, сессия панели останется. Продолжить?"
                                    color: Theme.error
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeNormal
                                    wrapMode: Text.WordWrap
                                }
                                AppButton {
                                    text: "Да, завершить"
                                    buttonType: "danger"
                                    onClicked: {
                                        root.confirmTerminate = false
                                        appController.terminate_other_sessions_first()
                                    }
                                }
                                AppButton { text: "Отмена"; buttonType: "secondary"; onClicked: root.confirmTerminate = false }
                            }
                        }
                    }
                }

                // ---- Результаты: сессии и коды ----
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16

                    Surface {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 220
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 8
                            SectionTitle { title: "Активные сессии" }
                            ScrollView {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                TextArea {
                                    id: sessionsArea
                                    readOnly: true
                                    selectByMouse: true
                                    placeholderText: "Нажмите «Активные сессии»"
                                    placeholderTextColor: Theme.textMuted
                                    color: Theme.textPrimary
                                    font.family: "Consolas"
                                    font.pixelSize: 12
                                    wrapMode: TextEdit.NoWrap
                                    background: Rectangle { color: "transparent" }
                                }
                            }
                        }
                    }

                    Surface {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.preferredHeight: 220
                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 8
                            RowLayout {
                                Layout.fillWidth: true
                                SectionTitle { title: "Коды из чата 777000" }
                                AppButton {
                                    text: "Копировать"
                                    buttonType: "secondary"
                                    enabled: codesArea.text !== ""
                                    onClicked: { codesArea.selectAll(); codesArea.copy(); codesArea.deselect() }
                                }
                            }
                            ScrollView {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                TextArea {
                                    id: codesArea
                                    readOnly: true
                                    selectByMouse: true
                                    placeholderText: "Нажмите «Показать последний код»"
                                    placeholderTextColor: Theme.textMuted
                                    color: Theme.accent
                                    font.family: "Consolas"
                                    font.pixelSize: 15
                                    font.bold: true
                                    wrapMode: TextEdit.NoWrap
                                    background: Rectangle { color: "transparent" }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Контроллер выставляет manageBusy(true), но сбрасывает его только для профиля; все остальные
    // операции заканчиваются сигналом manageStatus. Поэтому busy сбрасываем по manageStatus
    // (кроме стартового сообщения фонового обновления профиля).
    Connections {
        target: appController
        function onManageBusy(b) { root.busy = b }
        function onManageStatus(message) {
            if (message.indexOf("Profile update started") !== 0)
                root.busy = false
        }
        function onSessionsListed(text) { sessionsArea.text = text }
        function onCodesFetched(text) { codesArea.text = text }
    }
}
