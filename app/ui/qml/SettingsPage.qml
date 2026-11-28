import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property string statusMessage: ""

    // Bound from controller on load / save
    property int maxTasks: 20
    property int maxChecks: 10
    property real checkPause: 0.4
    property real mailMin: 1.5
    property real mailMax: 4.0
    property bool mailRotate: true
    property string telegramPath: ""
    property string convertDir: ""

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacingMedium

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Настройки"
                color: Theme.textPrimary
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeHeader
                font.bold: true
            }
            Item { Layout.fillWidth: true }
            AppButton {
                text: "Сохранить"
                buttonType: "primary"
                onClicked: appController.save_settings(
                    root.maxTasks,
                    root.maxChecks,
                    root.checkPause,
                    root.mailMin,
                    root.mailMax,
                    root.mailRotate,
                    root.telegramPath,
                    root.convertDir
                )
            }
            AppButton {
                text: "Сбросить"
                buttonType: "secondary"
                onClicked: appController.reset_settings()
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
                    implicitHeight: concCol.implicitHeight + 24
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.color: Theme.border
                    border.width: 1

                    ColumnLayout {
                        id: concCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 8

                        Text {
                            text: "Параллельность"
                            color: Theme.textPrimary
                            font.bold: true
                            font.pixelSize: Theme.fontSizeLarge
                        }

                        GridLayout {
                            columns: 2
                            columnSpacing: 16
                            rowSpacing: 8
                            Layout.fillWidth: true

                            Text { text: "Макс. задач"; color: Theme.textSecondary }
                            SpinBox {
                                from: 1; to: 100; value: root.maxTasks
                                editable: true
                                onValueChanged: root.maxTasks = value
                            }

                            Text { text: "Макс. проверок одновременно"; color: Theme.textSecondary }
                            SpinBox {
                                from: 1; to: 50; value: root.maxChecks
                                editable: true
                                onValueChanged: root.maxChecks = value
                            }

                            Text { text: "Пауза между проверками (с)"; color: Theme.textSecondary }
                            SpinBox {
                                from: 0; to: 30; value: Math.round(root.checkPause * 10)
                                editable: true
                                // store as tenths
                                textFromValue: function(v) { return (v / 10).toFixed(1) }
                                valueFromText: function(t) { return Math.round(parseFloat(t) * 10) }
                                onValueChanged: root.checkPause = value / 10.0
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: mailCol.implicitHeight + 24
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.color: Theme.border
                    border.width: 1

                    ColumnLayout {
                        id: mailCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 8

                        Text {
                            text: "Рассылка (по умолчанию)"
                            color: Theme.textPrimary
                            font.bold: true
                            font.pixelSize: Theme.fontSizeLarge
                        }

                        GridLayout {
                            columns: 2
                            columnSpacing: 16
                            rowSpacing: 8
                            Layout.fillWidth: true

                            Text { text: "Задержка min (с)"; color: Theme.textSecondary }
                            SpinBox {
                                from: 0; to: 600; value: Math.round(root.mailMin)
                                editable: true
                                onValueChanged: root.mailMin = value
                            }
                            Text { text: "Задержка max (с)"; color: Theme.textSecondary }
                            SpinBox {
                                from: 0; to: 600; value: Math.round(root.mailMax)
                                editable: true
                                onValueChanged: root.mailMax = value
                            }
                        }

                        CheckBox {
                            id: rotBox
                            checked: root.mailRotate
                            onCheckedChanged: root.mailRotate = checked
                            contentItem: Text {
                                text: "Ротация аккаунтов по умолчанию"
                                color: Theme.textPrimary
                                font.pixelSize: 13
                                leftPadding: rotBox.indicator.width + 8
                                verticalAlignment: Text.AlignVCenter
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: pathCol.implicitHeight + 24
                    radius: Theme.radiusMedium
                    color: Theme.surface
                    border.color: Theme.border
                    border.width: 1

                    ColumnLayout {
                        id: pathCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 8

                        Text {
                            text: "Пути"
                            color: Theme.textPrimary
                            font.bold: true
                            font.pixelSize: Theme.fontSizeLarge
                        }

                        Text { text: "Telegram.exe (Portable)"; color: Theme.textSecondary; font.pixelSize: 12 }
                        RowLayout {
                            Layout.fillWidth: true
                            TextField {
                                Layout.fillWidth: true
                                text: root.telegramPath
                                color: Theme.textPrimary
                                placeholderText: "data/Telegram/Telegram.exe или полный путь"
                                placeholderTextColor: Theme.textMuted
                                background: Rectangle { color: Theme.background; radius: 6; border.color: Theme.border }
                                onTextChanged: root.telegramPath = text
                            }
                            AppButton {
                                text: "Обзор..."
                                buttonType: "secondary"
                                onClicked: appController.pick_telegram_exe()
                            }
                        }

                        Text { text: "Папка экспорта конвертации"; color: Theme.textSecondary; font.pixelSize: 12 }
                        RowLayout {
                            Layout.fillWidth: true
                            TextField {
                                Layout.fillWidth: true
                                text: root.convertDir
                                color: Theme.textPrimary
                                placeholderText: "data/export"
                                placeholderTextColor: Theme.textMuted
                                background: Rectangle { color: Theme.background; radius: 6; border.color: Theme.border }
                                onTextChanged: root.convertDir = text
                            }
                            AppButton {
                                text: "Обзор..."
                                buttonType: "secondary"
                                onClicked: appController.pick_convert_output_dir()
                            }
                        }

                        Text {
                            text: "Данные хранятся рядом с приложением (data/). Не используется AppData."
                            color: Theme.textMuted
                            font.pixelSize: Theme.fontSizeSmall
                            wrapMode: Text.WordWrap
                            Layout.fillWidth: true
                        }
                    }
                }

                Text {
                    text: root.statusMessage
                    color: Theme.accent
                    font.pixelSize: 13
                    visible: root.statusMessage !== ""
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    Component.onCompleted: appController.load_settings_to_ui()

    Connections {
        target: appController
        function onSettingsLoaded(maxTasks, maxChecks, checkPause, mailMin, mailMax, mailRotate, telegramPath, convertDir) {
            root.maxTasks = maxTasks
            root.maxChecks = maxChecks
            root.checkPause = checkPause
            root.mailMin = mailMin
            root.mailMax = mailMax
            root.mailRotate = mailRotate
            root.telegramPath = telegramPath
            root.convertDir = convertDir
        }
        function onSettingsStatus(message) {
            root.statusMessage = message
        }
    }
}
