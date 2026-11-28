import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property bool checking: false
    property int progressValue: 0
    property string progressMessage: ""
    property string reportText: ""
    property bool checkSpam: true

    // Summary counters from last report (updated via simple parse or signals)
    property int cntActive: 0
    property int cntDead: 0
    property int cntSpam: 0
    property int cntOther: 0

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacingMedium

        RowLayout {
            Layout.fillWidth: true
            Text {
                text: "Проверки аккаунтов"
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

        // Actions card
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: actionsCol.implicitHeight + 24
            radius: Theme.radiusMedium
            color: Theme.surface
            border.color: Theme.border
            border.width: 1

            ColumnLayout {
                id: actionsCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 12

                Text {
                    text: "Что проверяется"
                    color: Theme.textPrimary
                    font.bold: true
                    font.pixelSize: Theme.fontSizeNormal
                }

                Text {
                    text: "• Работоспособность (живой / сессия слетела)\n"
                          + "• Номер, username, имя из профиля\n"
                          + "• Расширенный статус (заморожен / забанен / 2FA)\n"
                          + "• Спамблок через @SpamBot (опционально)"
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontSizeSmall
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                RowLayout {
                    spacing: 12
                    CheckBox {
                        id: spamBox
                        checked: root.checkSpam
                        onCheckedChanged: root.checkSpam = checked
                        contentItem: Text {
                            text: "Проверять спамблок (@SpamBot)"
                            color: Theme.textPrimary
                            font.pixelSize: 13
                            leftPadding: spamBox.indicator.width + 8
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                    Item { Layout.fillWidth: true }
                    AppButton {
                        text: "Проверить выбранные"
                        buttonType: "primary"
                        enabled: !root.checking && accountsModel.selected_ids().length > 0
                        onClicked: appController.start_check_selected(root.checkSpam)
                    }
                    AppButton {
                        text: "Проверить все"
                        buttonType: "secondary"
                        enabled: !root.checking
                        onClicked: appController.start_check_all(root.checkSpam)
                    }
                }

                Text {
                    text: "Выберите аккаунты на вкладке «Аккаунты» или запустите проверку всех.\n"
                          + "Проверки идут в фоне с ограничением параллельности; результаты сохраняются в БД."
                    color: Theme.textMuted
                    font.pixelSize: Theme.fontSizeSmall
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }
        }

        // Summary badges
        RowLayout {
            Layout.fillWidth: true
            spacing: 12
            visible: root.reportText !== "" || root.checking

            Rectangle {
                Layout.fillWidth: true
                height: 56
                radius: Theme.radiusMedium
                color: Theme.surface
                border.color: Theme.border
                border.width: 1
                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Text { text: String(root.cntActive); color: Theme.success; font.bold: true; font.pixelSize: 18; anchors.horizontalCenter: parent.horizontalCenter }
                    Text { text: "Активны"; color: Theme.textMuted; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                height: 56
                radius: Theme.radiusMedium
                color: Theme.surface
                border.color: Theme.border
                border.width: 1
                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Text { text: String(root.cntDead); color: Theme.error; font.bold: true; font.pixelSize: 18; anchors.horizontalCenter: parent.horizontalCenter }
                    Text { text: "Слетели"; color: Theme.textMuted; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                height: 56
                radius: Theme.radiusMedium
                color: Theme.surface
                border.color: Theme.border
                border.width: 1
                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Text { text: String(root.cntSpam); color: Theme.warning; font.bold: true; font.pixelSize: 18; anchors.horizontalCenter: parent.horizontalCenter }
                    Text { text: "Спамблок"; color: Theme.textMuted; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                height: 56
                radius: Theme.radiusMedium
                color: Theme.surface
                border.color: Theme.border
                border.width: 1
                Column {
                    anchors.centerIn: parent
                    spacing: 2
                    Text { text: String(root.cntOther); color: Theme.info; font.bold: true; font.pixelSize: 18; anchors.horizontalCenter: parent.horizontalCenter }
                    Text { text: "Прочее"; color: Theme.textMuted; font.pixelSize: 11; anchors.horizontalCenter: parent.horizontalCenter }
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
            visible: root.checking || root.progressMessage !== ""

            ColumnLayout {
                id: progCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 8

                RowLayout {
                    Text {
                        text: root.checking ? "Проверка идёт…" : "Последняя проверка"
                        color: Theme.textPrimary
                        font.bold: true
                        Layout.fillWidth: true
                    }
                    Badge {
                        text: root.checking ? "running" : "done"
                        badgeType: root.checking ? "info" : "success"
                    }
                }
                ProgressBar {
                    Layout.fillWidth: true
                    from: 0; to: 100; value: root.progressValue
                    visible: root.checking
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
                        text: "Отчёт проверок"
                        color: Theme.textPrimary
                        font.bold: true
                        font.pixelSize: Theme.fontSizeLarge
                        Layout.fillWidth: true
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
            visible: !root.checking && root.reportText === ""
            Text {
                anchors.centerIn: parent
                text: "Выберите аккаунты и нажмите «Проверить выбранные» или «Проверить все»"
                color: Theme.textMuted
                font.pixelSize: Theme.fontSizeNormal
            }
        }
    }

    function parseSummary(text) {
        // Simple line parse for counters
        root.cntActive = 0; root.cntDead = 0; root.cntSpam = 0; root.cntOther = 0
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i]
            if (line.indexOf("Активны:") === 0 || line.indexOf("Активны:") >= 0)
                root.cntActive = parseInt(line.replace(/\D/g, "")) || 0
            else if (line.indexOf("Слетели:") >= 0)
                root.cntDead = parseInt(line.replace(/\D/g, "")) || 0
            else if (line.indexOf("Спамблок:") >= 0)
                root.cntSpam = parseInt(line.replace(/\D/g, "")) || 0
        }
        // Other = total - active - dead - spam (approx from remaining lines)
        var total = 0
        for (var j = 0; j < lines.length; j++) {
            if (lines[j].indexOf("Всего:") >= 0)
                total = parseInt(lines[j].replace(/\D/g, "")) || 0
        }
        root.cntOther = Math.max(0, total - root.cntActive - root.cntDead - root.cntSpam)
    }

    Connections {
        target: appController
        function onCheckStarted(taskId) {
            root.checking = true
            root.progressValue = 0
            root.progressMessage = "Подготовка…"
            root.reportText = ""
        }
        function onCheckProgress(value, message) {
            root.progressValue = value
            root.progressMessage = message
        }
        function onCheckFinished(taskId, summary) {
            root.checking = false
            root.progressValue = 100
            root.progressMessage = "Готово"
            root.reportText = summary
            root.parseSummary(summary)
        }
    }
}
