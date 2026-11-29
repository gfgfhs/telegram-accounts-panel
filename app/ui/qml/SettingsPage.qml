import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root

    property string tgPath: ""
    property string convertDir: ""
    property string errorText: ""

    function num(s) { return parseFloat(String(s).replace(",", ".")) }

    function save() {
        var tasks = parseInt(fTasks.text), checks = parseInt(fChecks.text)
        var pause = num(fPause.text), mmin = num(fMin.text), mmax = num(fMax.text)
        if (isNaN(tasks) || tasks < 1 || isNaN(checks) || checks < 1) {
            root.errorText = "Лимиты подключений — целые числа от 1"
            return
        }
        if (isNaN(pause) || pause < 0 || isNaN(mmin) || mmin < 0 || isNaN(mmax) || mmax < 0) {
            root.errorText = "Паузы укажите числами (секунды), например 0.5"
            return
        }
        if (mmax < mmin) { var t = mmin; mmin = mmax; mmax = t }
        root.errorText = ""
        appController.save_settings(tasks, checks, pause, mmin, mmax, rotate.checked, root.tgPath, root.convertDir)
    }

    component PathRow: RowLayout {
        id: pr
        property string value: ""
        property string placeholder: ""
        signal pick()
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
                text: pr.value !== "" ? pr.value : pr.placeholder
                color: pr.value !== "" ? Theme.textPrimary : Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeNormal
                elide: Text.ElideMiddle
            }
        }
        AppButton { text: "Выбрать…"; buttonType: "secondary"; onClicked: pr.pick() }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        PageHeader {
            title: "Настройки"
            subtitle: "Хранятся в data/settings.json рядом с программой"
            AppButton { text: "Сбросить"; buttonType: "ghost"; onClicked: appController.reset_settings() }
            AppButton { text: "Сохранить"; onClicked: root.save() }
        }

        Text {
            Layout.fillWidth: true
            visible: root.errorText !== ""
            text: root.errorText
            color: Theme.error
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeNormal
        }

        ScrollView {
            id: scroll
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: availableWidth
            ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

            ColumnLayout {
                width: scroll.availableWidth
                spacing: 16

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16

                    Surface {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredHeight: aCol.implicitHeight + 36
                        ColumnLayout {
                            id: aCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 18
                            spacing: 12
                            SectionTitle { title: "Параллелизм"; hint: "Меньше подключений — меньше риск ограничений от Telegram" }

                            FieldLabel { text: "Задач одновременно (применится после перезапуска)" }
                            AppField { id: fTasks; Layout.fillWidth: true }
                            FieldLabel { text: "Одновременных подключений при проверке" }
                            AppField { id: fChecks; Layout.fillWidth: true }
                            FieldLabel { text: "Пауза между проверками, с" }
                            AppField { id: fPause; Layout.fillWidth: true }
                        }
                    }

                    Surface {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredHeight: bCol.implicitHeight + 36
                        ColumnLayout {
                            id: bCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 18
                            spacing: 12
                            SectionTitle { title: "Рассылка по умолчанию"; hint: "Значения, которые подставляются в мастер рассылки" }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    FieldLabel { text: "Пауза от, с" }
                                    AppField { id: fMin; Layout.fillWidth: true }
                                }
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    FieldLabel { text: "Пауза до, с" }
                                    AppField { id: fMax; Layout.fillWidth: true }
                                }
                            }
                            AppSwitch {
                                id: rotate
                                text: "Распределять получателей между аккаунтами"
                            }
                        }
                    }
                }

                Surface {
                    Layout.fillWidth: true
                    Layout.preferredHeight: cCol.implicitHeight + 36
                    ColumnLayout {
                        id: cCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 18
                        spacing: 12
                        SectionTitle { title: "Пути"; hint: "Программа ничего не пишет в реестр и AppData: все данные лежат в папке data рядом с .exe" }

                        FieldLabel { text: "Telegram Portable (Telegram.exe) — для входа в аккаунт" }
                        PathRow {
                            value: root.tgPath
                            placeholder: "Не выбрано"
                            onPick: appController.pick_telegram_exe()
                        }

                        FieldLabel { text: "Папка вывода конвертации" }
                        PathRow {
                            value: root.convertDir
                            placeholder: "data/export (по умолчанию)"
                            onPick: appController.pick_convert_output_dir()
                        }
                    }
                }

                Surface {
                    Layout.fillWidth: true
                    Layout.preferredHeight: dCol.implicitHeight + 36
                    opacity: 0.6
                    ColumnLayout {
                        id: dCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 18
                        spacing: 6
                        SectionTitle { title: "Прокси и шифрование сессий"; hint: "Не входят в версию 1.0. Хранилище подготовлено, чтобы добавить их без переделки." }
                    }
                }
            }
        }
    }

    Connections {
        target: appController

        function onSettingsLoaded(maxTasks, maxChecks, pause, mailMin, mailMax, rotateMail, tgPath, convertDir) {
            fTasks.text = String(maxTasks)
            fChecks.text = String(maxChecks)
            fPause.text = Number(pause).toFixed(1)
            fMin.text = Number(mailMin).toFixed(1)
            fMax.text = Number(mailMax).toFixed(1)
            rotate.checked = rotateMail
            root.tgPath = tgPath
            root.convertDir = convertDir
        }
    }

    Component.onCompleted: appController.load_settings_to_ui()
}
