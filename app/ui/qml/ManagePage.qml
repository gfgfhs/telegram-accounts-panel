import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property string statusMessage: ""
    property string codesText: ""
    property string sessionsText: ""
    property bool busy: false

    // Form fields
    property string fieldGroup: ""
    property string fieldTags: ""
    property string fieldNote: ""
    property string fieldFirstName: ""
    property string fieldLastName: ""
    property string fieldAbout: ""

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacingMedium

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Управление аккаунтами"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeHeader
                font.bold: true
            }
            Item { Layout.fillWidth: true }
            Text {
                text: "Выбрано: " + accountsModel.selected_ids().length
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSizeNormal
            }
        }

        ScrollView {
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: availableWidth

            ColumnLayout {
                width: parent.width
                spacing: Theme.spacingMedium

                // --- Metadata ---
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: metaCol.implicitHeight + 24
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.color: Theme.border
                    border.width: 1

                    ColumnLayout {
                        id: metaCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 8

                        Text {
                            text: "Группа, теги, заметка"
                            color: Theme.textPrimary
                            font.bold: true
                            font.pixelSize: Theme.fontSizeLarge
                        }

                        GridLayout {
                            columns: 2
                            columnSpacing: 12
                            rowSpacing: 8
                            Layout.fillWidth: true

                            Text { text: "Группа"; color: Theme.textSecondary; font.pixelSize: 13 }
                            TextField {
                                Layout.fillWidth: true
                                placeholderText: "Основная / Резерв…"
                                color: Theme.textPrimary
                                placeholderTextColor: Theme.textMuted
                                background: Rectangle { color: Theme.background; radius: 6; border.color: Theme.border }
                                onTextChanged: root.fieldGroup = text
                            }

                            Text { text: "Теги"; color: Theme.textSecondary; font.pixelSize: 13 }
                            TextField {
                                Layout.fillWidth: true
                                placeholderText: "tag1, tag2"
                                color: Theme.textPrimary
                                placeholderTextColor: Theme.textMuted
                                background: Rectangle { color: Theme.background; radius: 6; border.color: Theme.border }
                                onTextChanged: root.fieldTags = text
                            }

                            Text { text: "Заметка"; color: Theme.textSecondary; font.pixelSize: 13 }
                            TextField {
                                Layout.fillWidth: true
                                placeholderText: "примечание"
                                color: Theme.textPrimary
                                placeholderTextColor: Theme.textMuted
                                background: Rectangle { color: Theme.background; radius: 6; border.color: Theme.border }
                                onTextChanged: root.fieldNote = text
                            }
                        }

                        RowLayout {
                            spacing: 8
                            AppButton {
                                text: "Применить группу к выбранным"
                                buttonType: "secondary"
                                enabled: !root.busy
                                onClicked: appController.set_group_selected(root.fieldGroup)
                            }
                            AppButton {
                                text: "Добавить теги"
                                buttonType: "secondary"
                                enabled: !root.busy
                                onClicked: appController.add_tags_selected(root.fieldTags)
                            }
                            AppButton {
                                text: "Сохранить заметку (первый)"
                                buttonType: "secondary"
                                enabled: !root.busy
                                onClicked: appController.save_note_first_selected(root.fieldNote)
                            }
                        }
                    }
                }

                // --- Profile ---
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: profCol.implicitHeight + 24
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.color: Theme.border
                    border.width: 1

                    ColumnLayout {
                        id: profCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 8

                        Text {
                            text: "Массовая смена профиля"
                            color: Theme.textPrimary
                            font.bold: true
                            font.pixelSize: Theme.fontSizeLarge
                        }

                        GridLayout {
                            columns: 2
                            columnSpacing: 12
                            rowSpacing: 8
                            Layout.fillWidth: true

                            Text { text: "Имя"; color: Theme.textSecondary; font.pixelSize: 13 }
                            TextField {
                                Layout.fillWidth: true
                                color: Theme.textPrimary
                                placeholderTextColor: Theme.textMuted
                                background: Rectangle { color: Theme.background; radius: 6; border.color: Theme.border }
                                onTextChanged: root.fieldFirstName = text
                            }
                            Text { text: "Фамилия"; color: Theme.textSecondary; font.pixelSize: 13 }
                            TextField {
                                Layout.fillWidth: true
                                color: Theme.textPrimary
                                placeholderTextColor: Theme.textMuted
                                background: Rectangle { color: Theme.background; radius: 6; border.color: Theme.border }
                                onTextChanged: root.fieldLastName = text
                            }
                            Text { text: "О себе"; color: Theme.textSecondary; font.pixelSize: 13 }
                            TextField {
                                Layout.fillWidth: true
                                color: Theme.textPrimary
                                placeholderTextColor: Theme.textMuted
                                background: Rectangle { color: Theme.background; radius: 6; border.color: Theme.border }
                                onTextChanged: root.fieldAbout = text
                            }
                        }

                        AppButton {
                            text: "Обновить профиль у выбранных"
                            buttonType: "primary"
                            enabled: !root.busy && accountsModel.selected_ids().length > 0
                            onClicked: appController.update_profile_selected(
                                root.fieldFirstName, root.fieldLastName, root.fieldAbout
                            )
                        }
                    }
                }

                // --- Sessions / codes / portable (first selected) ---
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: actCol.implicitHeight + 24
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.color: Theme.border
                    border.width: 1

                    ColumnLayout {
                        id: actCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 8

                        Text {
                            text: "Действия для первого выбранного аккаунта"
                            color: Theme.textPrimary
                            font.bold: true
                            font.pixelSize: Theme.fontSizeLarge
                        }

                        RowLayout {
                            spacing: 8
                            AppButton {
                                text: "Активные сессии"
                                buttonType: "secondary"
                                enabled: !root.busy
                                onClicked: appController.list_sessions_first_selected()
                            }
                            AppButton {
                                text: "Сбросить другие сессии"
                                buttonType: "danger"
                                enabled: !root.busy
                                onClicked: appController.terminate_other_sessions_first()
                            }
                            AppButton {
                                text: "Коды из 777000"
                                buttonType: "secondary"
                                enabled: !root.busy
                                onClicked: appController.fetch_codes_first_selected()
                            }
                            AppButton {
                                text: "Запустить Portable"
                                buttonType: "primary"
                                enabled: !root.busy
                                onClicked: appController.launch_portable_first_selected()
                            }
                        }

                        Text {
                            text: "Portable: нужен формат tdata и Telegram.exe в data/Telegram/ или установленный Telegram Desktop."
                            color: Theme.textMuted
                            font.pixelSize: Theme.fontSizeSmall
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }

                        Text {
                            visible: root.sessionsText !== ""
                            text: "Сессии:\n" + root.sessionsText
                            color: Theme.textSecondary
                            font.family: "Consolas, monospace"
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }

                        Text {
                            visible: root.codesText !== ""
                            text: "Коды:\n" + root.codesText
                            color: Theme.accent
                            font.family: "Consolas, monospace"
                            font.pixelSize: 14
                            font.bold: true
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                    }
                }

                Text {
                    text: root.statusMessage
                    color: Theme.textSecondary
                    font.pixelSize: 13
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                    visible: root.statusMessage !== ""
                }
            }
        }
    }

    Connections {
        target: appController
        function onManageStatus(message) {
            root.statusMessage = message
            root.busy = false
        }
        function onManageBusy(flag) {
            root.busy = flag
        }
        function onSessionsListed(text) {
            root.sessionsText = text
            root.busy = false
        }
        function onCodesFetched(text) {
            root.codesText = text
            root.busy = false
        }
    }
}
