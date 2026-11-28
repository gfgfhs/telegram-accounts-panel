import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property bool sending: false
    property int progressValue: 0
    property string progressMessage: ""
    property string reportText: ""
    property string mediaPath: ""

    property string messageText: ""
    property string targetsText: ""
    property real delayMin: 1.5
    property real delayMax: 4.0
    property bool rotateAccounts: true

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacingMedium

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Рассылка"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeHeader
                font.bold: true
            }
            Item { Layout.fillWidth: true }
            Text {
                text: "Аккаунтов выбрано: " + accountsModel.selected_ids().length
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

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: formCol.implicitHeight + 24
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.color: Theme.border
                    border.width: 1

                    ColumnLayout {
                        id: formCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 10

                        Text {
                            text: "Получатели (username / @user / +phone / id — по одному на строку)"
                            color: Theme.textPrimary
                            font.bold: true
                        }

                        ScrollView {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 100
                            clip: true
                            TextArea {
                                id: targetsArea
                                wrapMode: TextEdit.Wrap
                                color: Theme.textPrimary
                                font.pixelSize: 13
                                placeholderText: "@username\n+79001234567\n123456789"
                                background: Rectangle { color: Theme.background; radius: 6; border.color: Theme.border }
                                onTextChanged: root.targetsText = text
                            }
                        }

                        Text {
                            text: "Текст сообщения"
                            color: Theme.textPrimary
                            font.bold: true
                        }

                        ScrollView {
                            Layout.fillWidth: true
                            Layout.preferredHeight: 120
                            clip: true
                            TextArea {
                                id: msgArea
                                wrapMode: TextEdit.Wrap
                                color: Theme.textPrimary
                                font.pixelSize: 13
                                placeholderText: "Текст сообщения..."
                                background: Rectangle { color: Theme.background; radius: 6; border.color: Theme.border }
                                onTextChanged: root.messageText = text
                            }
                        }

                        RowLayout {
                            spacing: 8
                            AppButton {
                                text: root.mediaPath === "" ? "Прикрепить файл" : "Файл: " + root.mediaPath.split(/[\\/]/).pop()
                                buttonType: "secondary"
                                onClicked: appController.pick_mail_media()
                            }
                            AppButton {
                                text: "Убрать файл"
                                buttonType: "secondary"
                                visible: root.mediaPath !== ""
                                onClicked: {
                                    root.mediaPath = ""
                                    appController.clear_mail_media()
                                }
                            }
                            Item { Layout.fillWidth: true }
                        }

                        GridLayout {
                            columns: 4
                            columnSpacing: 12
                            rowSpacing: 8
                            Layout.fillWidth: true

                            Text { text: "Задержка min (с)"; color: Theme.textSecondary; font.pixelSize: 12 }
                            SpinBox {
                                from: 0; to: 600; value: 2
                                editable: true
                                onValueChanged: root.delayMin = value
                            }
                            Text { text: "max (с)"; color: Theme.textSecondary; font.pixelSize: 12 }
                            SpinBox {
                                from: 0; to: 600; value: 5
                                editable: true
                                onValueChanged: root.delayMax = value
                            }
                        }

                        CheckBox {
                            id: rotateBox
                            checked: true
                            onCheckedChanged: root.rotateAccounts = checked
                            contentItem: Text {
                                text: "Ротация аккаунтов (каждый получатель — следующий аккаунт)"
                                color: Theme.textPrimary
                                font.pixelSize: 13
                                leftPadding: rotateBox.indicator.width + 8
                                verticalAlignment: Text.AlignVCenter
                            }
                        }

                        Text {
                            text: "Если ротация выкл: каждый выбранный аккаунт отправит всем получателям.\n"
                                  + "FloodWait обрабатывается автоматически (ожидание + повтор)."
                            color: Theme.textMuted
                            font.pixelSize: Theme.fontSizeSmall
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }

                        RowLayout {
                            spacing: 8
                            AppButton {
                                text: "Запустить рассылку"
                                buttonType: "primary"
                                enabled: !root.sending && accountsModel.selected_ids().length > 0
                                onClicked: appController.start_mailing(
                                    root.targetsText,
                                    root.messageText,
                                    root.delayMin,
                                    root.delayMax,
                                    root.rotateAccounts
                                )
                            }
                            AppButton {
                                text: "Сохранить отчёт"
                                buttonType: "secondary"
                                enabled: root.reportText !== ""
                                onClicked: appController.save_mail_report()
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: progCol.implicitHeight + 24
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.color: Theme.border
                    border.width: 1
                    visible: root.sending || root.progressMessage !== ""

                    ColumnLayout {
                        id: progCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Text {
                                text: root.sending ? "Рассылка идёт..." : "Последняя рассылка"
                                color: Theme.textPrimary
                                font.bold: true
                                Layout.fillWidth: true
                            }
                            Badge {
                                text: root.sending ? "running" : "done"
                                badgeType: root.sending ? "info" : "success"
                            }
                        }
                        ProgressBar {
                            Layout.fillWidth: true
                            from: 0; to: 100; value: root.progressValue
                            visible: root.sending
                        }
                        Text {
                            text: root.progressMessage
                            color: Theme.textSecondary
                            font.pixelSize: 12
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 200
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.color: Theme.border
                    border.width: 1
                    visible: root.reportText !== ""

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8
                        Text {
                            text: "Отчёт"
                            color: Theme.textPrimary
                            font.bold: true
                        }
                        ScrollView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            TextArea {
                                readOnly: true
                                text: root.reportText
                                color: Theme.textPrimary
                                font.family: "Consolas, monospace"
                                font.pixelSize: 12
                                wrapMode: TextEdit.NoWrap
                                background: Rectangle { color: "transparent" }
                                selectByMouse: true
                            }
                        }
                    }
                }
            }
        }
    }

    Connections {
        target: appController
        function onMailStarted(taskId) {
            root.sending = true
            root.progressValue = 0
            root.progressMessage = "Подготовка..."
            root.reportText = ""
        }
        function onMailProgress(value, message) {
            root.progressValue = value
            root.progressMessage = message
        }
        function onMailFinished(taskId, summary) {
            root.sending = false
            root.progressValue = 100
            root.progressMessage = "Готово"
            root.reportText = summary
        }
        function onMailMediaPicked(path) {
            root.mediaPath = path
        }
    }
}
