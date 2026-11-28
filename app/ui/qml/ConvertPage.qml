import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property bool converting: false
    property int progressValue: 0
    property string progressMessage: ""
    property string reportText: ""
    property string targetFormat: "telethon"
    property bool verifyAfter: false
    property string outputDir: ""

    Component.onCompleted: {
        root.outputDir = appController.convert_output_dir()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacingMedium

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Конвертация сессий"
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

        // Settings card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: settingsCol.implicitHeight + 24
            radius: Theme.radiusMedium
            color: Theme.surface
            border.color: Theme.border
            border.width: 1

            ColumnLayout {
                id: settingsCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 12

                Text {
                    text: "Целевой формат"
                    color: Theme.textPrimary
                    font.bold: true
                    font.pixelSize: Theme.fontSizeNormal
                }

                RowLayout {
                    spacing: 12
                    Repeater {
                        model: [
                            { id: "telethon", label: "Telethon (.session)" },
                            { id: "pyrogram", label: "Pyrogram (.session)" },
                            { id: "tdata", label: "tdata (папка)" }
                        ]
                        delegate: Rectangle {
                            height: 36
                            width: fmtLabel.implicitWidth + 24
                            radius: Theme.radiusSmall
                            color: root.targetFormat === modelData.id ? Theme.accent : Theme.surfaceHover
                            border.color: Theme.border
                            border.width: 1

                            Text {
                                id: fmtLabel
                                anchors.centerIn: parent
                                text: modelData.label
                                color: root.targetFormat === modelData.id ? "#1e1e2e" : Theme.textPrimary
                                font.pixelSize: 13
                                font.bold: root.targetFormat === modelData.id
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.targetFormat = modelData.id
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text {
                        text: "Папка вывода:"
                        color: Theme.textSecondary
                        font.pixelSize: 13
                    }
                    Text {
                        text: root.outputDir || "—"
                        color: Theme.textPrimary
                        font.pixelSize: 13
                        elide: Text.ElideMiddle
                        Layout.fillWidth: true
                    }
                    AppButton {
                        text: "Обзор…"
                        buttonType: "secondary"
                        enabled: !root.converting
                        onClicked: {
                            appController.pick_convert_output_dir()
                            root.outputDir = appController.convert_output_dir()
                        }
                    }
                }

                RowLayout {
                    spacing: 8
                    CheckBox {
                        id: verifyBox
                        checked: root.verifyAfter
                        onCheckedChanged: root.verifyAfter = checked
                        contentItem: Text {
                            text: "Проверить сессию после конвертации (get_me)"
                            color: Theme.textPrimary
                            font.pixelSize: 13
                            leftPadding: verifyBox.indicator.width + 8
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                    Item { Layout.fillWidth: true }
                    AppButton {
                        text: "Конвертировать выбранные"
                        buttonType: "primary"
                        enabled: !root.converting && accountsModel.selected_ids().length > 0
                        onClicked: appController.start_convert(root.targetFormat, root.verifyAfter)
                    }
                }

                Text {
                    text: "Выберите аккаунты на вкладке «Аккаунты», затем запустите конвертацию здесь.\nИсходные сессии не изменяются — результат пишется в папку вывода."
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontSizeSmall
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }

        // Progress
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: progCol.implicitHeight + 24
            radius: Theme.radiusMedium
            color: Theme.surface
            border.color: Theme.border
            border.width: 1
            visible: root.converting || root.progressMessage !== ""

            ColumnLayout {
                id: progCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 8

                RowLayout {
                    Text {
                        text: root.converting ? "Конвертация идёт…" : "Последняя конвертация"
                        color: Theme.textPrimary
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    Badge {
                        text: root.converting ? "running" : "done"
                        badgeType: root.converting ? "info" : "success"
                    }
                }
                ProgressBar {
                    Layout.fillWidth: true
                    from: 0; to: 100; value: root.progressValue
                    visible: root.converting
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

        // Report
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
                    Text {
                        text: "Отчёт конвертации"
                        color: Theme.textPrimary
                        font.bold: true
                        font.pixelSize: Theme.fontSizeLarge
                        Layout.fillWidth: true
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

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: !root.converting && root.reportText === ""
            Text {
                anchors.centerIn: parent
                text: "Выберите аккаунты и нажмите «Конвертировать выбранные»"
                color: Theme.textMuted
                font.pixelSize: Theme.fontSizeNormal
            }
        }
    }

    Connections {
        target: appController
        function onConvertStarted(taskId) {
            root.converting = true
            root.progressValue = 0
            root.progressMessage = "Подготовка…"
            root.reportText = ""
        }
        function onConvertProgress(value, message) {
            root.progressValue = value
            root.progressMessage = message
        }
        function onConvertFinished(taskId, summary) {
            root.converting = false
            root.progressValue = 100
            root.progressMessage = "Готово"
            root.reportText = summary
        }
    }
}
