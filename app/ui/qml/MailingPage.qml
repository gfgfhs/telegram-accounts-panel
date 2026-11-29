import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    signal navigate(int page)

    property int step: 0
    property string mediaPath: ""
    property bool running: false
    property int progressValue: 0
    property string progressMessage: ""
    property string reportText: ""
    property string errorText: ""
    property string currentTask: ""
    property var mstats: ({ total: 0, ok: 0, fail: 0, flood: 0 })
    property string paramError: ""

    readonly property var stepNames: ["Аккаунты", "Получатели", "Сообщение", "Параметры"]
    readonly property bool showRun: running || reportText !== "" || errorText !== ""
    readonly property int accCount: accountsModel.selectedCount
    readonly property var parsed: parseTargets(targetsArea.text)
    readonly property bool canNext: step === 0 ? accCount > 0
                                  : step === 1 ? parsed.list.length > 0
                                  : step === 2 ? (messageArea.text.trim() !== "" || mediaPath !== "")
                                  : true

    // Та же логика, что и в Python (_parse_targets): делим по строкам / "," / ";", убираем пустые и дубли.
    function parseTargets(raw) {
        var parts = raw.replace(/[;,]/g, "\n").split("\n")
        var out = [], seen = {}, dups = 0
        for (var i = 0; i < parts.length; i++) {
            var t = parts[i].trim()
            if (t === "") continue
            if (seen[t]) { dups++; continue }
            seen[t] = true
            out.push(t)
        }
        return { list: out, dups: dups }
    }

    function num(s) { return parseFloat(String(s).replace(",", ".")) }
    function fileName(p) { return p.split(/[\\/]/).pop() }

    function parseSummary(text) {
        var map = { "Всего": "total", "Успешно": "ok", "Ошибок": "fail", "FloodWait": "flood" }
        var res = { total: 0, ok: 0, fail: 0, flood: 0 }
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var m = lines[i].match(/^([^:]+):\s+(\d+)\s*$/)
            if (m && map[m[1].trim()] !== undefined)
                res[map[m[1].trim()]] = parseInt(m[2])
        }
        return res
    }

    function startMailing() {
        var dmin = num(dMin.text), dmax = num(dMax.text)
        if (isNaN(dmin) || isNaN(dmax) || dmin < 0 || dmax < 0) {
            root.paramError = "Укажите паузу числами, например 5 и 20"
            return
        }
        if (dmax < dmin) { var t = dmin; dmin = dmax; dmax = t }
        root.paramError = ""
        appController.start_mailing(root.parsed.list.join("\n"), messageArea.text, dmin, dmax, rotateSwitch.checked)
    }

    function resetRun() {
        root.reportText = ""
        root.errorText = ""
        root.step = 0
    }

    // Оценка длительности для шага «Параметры»
    function estimate() {
        var n = Math.max(1, root.accCount)
        var m = root.parsed.list.length
        var perAcc = rotateSwitch.checked ? Math.ceil(m / n) : m
        var avg = (num(dMin.text) + num(dMax.text)) / 2
        if (isNaN(avg)) return ""
        var sec = perAcc * avg
        return perAcc + " сообщ. на аккаунт, примерно " + (sec >= 90 ? Math.round(sec / 60) + " мин" : Math.round(sec) + " с")
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 16

        PageHeader {
            title: "Рассылка"
            subtitle: root.showRun ? "Ход и результат рассылки" : "Мастер: аккаунты → получатели → сообщение → параметры"
        }

        // =============== Мастер ===============
        StepBar {
            visible: !root.showRun
            steps: root.stepNames
            current: root.step
            onPicked: function(i) { root.step = i }
        }

        StackLayout {
            visible: !root.showRun
            Layout.fillWidth: true
            Layout.fillHeight: true
            currentIndex: root.step

            // ---- Шаг 1: аккаунты ----
            Surface {
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 16

                    SectionTitle {
                        title: "С каких аккаунтов отправлять"
                        hint: "Рассылка идёт с аккаунтов, отмеченных в списке (можно выбрать по группе, статусу или поиску)"
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 10
                            visible: root.accCount > 0
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: root.accCount
                                color: Theme.accent
                                font.family: Theme.fontFamily
                                font.pixelSize: 64
                                font.bold: true
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "аккаунтов выбрано"
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLarge
                            }
                            AppButton {
                                Layout.alignment: Qt.AlignHCenter
                                text: "Изменить выбор"
                                buttonType: "secondary"
                                onClicked: root.navigate(0)
                            }
                        }

                        EmptyState {
                            anchors.centerIn: parent
                            visible: root.accCount === 0
                            glyph: "\uE716"
                            title: "Аккаунты не выбраны"
                            subtitle: "Отметьте в списке аккаунты, с которых будет идти рассылка"
                            AppButton { text: "К списку аккаунтов"; onClicked: root.navigate(0) }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: note.implicitHeight + 24
                        radius: Theme.radiusMedium
                        color: Qt.rgba(Theme.warning.r, Theme.warning.g, Theme.warning.b, 0.10)
                        border.color: Qt.rgba(Theme.warning.r, Theme.warning.g, Theme.warning.b, 0.4)
                        border.width: 1
                        Text {
                            id: note
                            anchors.fill: parent
                            anchors.margins: 12
                            text: "Отправляйте сообщения только с своих аккаунтов и только тем получателям, которые согласны их получать. Нарушение правил Telegram ведёт к ограничениям аккаунтов."
                            color: Theme.warning
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSmall + 1
                            wrapMode: Text.WordWrap
                        }
                    }
                }
            }

            // ---- Шаг 2: получатели ----
            Surface {
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 14

                    SectionTitle {
                        title: "Получатели"
                        hint: "По одному в строке: username, номер или ID. Дубли и пустые строки убираются автоматически"
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.radiusMedium
                        color: Theme.background
                        border.width: 1
                        border.color: targetsArea.activeFocus ? Theme.accent : Theme.border

                        ScrollView {
                            anchors.fill: parent
                            anchors.margins: 4
                            clip: true
                            TextArea {
                                id: targetsArea
                                placeholderText: "@username\n+79001234567\n123456789"
                                placeholderTextColor: Theme.textMuted
                                color: Theme.textPrimary
                                selectByMouse: true
                                font.family: "Consolas"
                                font.pixelSize: 13
                                background: Rectangle { color: "transparent" }
                            }
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        Badge {
                            text: "Получателей: " + root.parsed.list.length
                            badgeType: root.parsed.list.length > 0 ? "success" : "default"
                        }
                        Badge {
                            visible: root.parsed.dups > 0
                            text: "Убрано дублей: " + root.parsed.dups
                            badgeType: "warning"
                        }
                        Item { Layout.fillWidth: true }
                        AppButton {
                            text: "Очистить"
                            buttonType: "ghost"
                            enabled: targetsArea.text !== ""
                            onClicked: targetsArea.text = ""
                        }
                        AppButton {
                            text: "Убрать дубли в поле"
                            buttonType: "secondary"
                            enabled: root.parsed.dups > 0
                            onClicked: targetsArea.text = root.parsed.list.join("\n")
                        }
                    }
                }
            }

            // ---- Шаг 3: сообщение ----
            Surface {
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 24

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        spacing: 12

                        SectionTitle { title: "Сообщение"; hint: "Можно только текст, только вложение или вместе (текст станет подписью)" }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Theme.radiusMedium
                            color: Theme.background
                            border.width: 1
                            border.color: messageArea.activeFocus ? Theme.accent : Theme.border

                            ScrollView {
                                anchors.fill: parent
                                anchors.margins: 4
                                clip: true
                                TextArea {
                                    id: messageArea
                                    wrapMode: TextEdit.Wrap
                                    placeholderText: "Текст сообщения…"
                                    placeholderTextColor: Theme.textMuted
                                    color: Theme.textPrimary
                                    selectByMouse: true
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeNormal + 1
                                    background: Rectangle { color: "transparent" }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10
                            AppButton {
                                text: root.mediaPath === "" ? "Прикрепить файл…" : "Заменить файл…"
                                buttonType: "secondary"
                                onClicked: appController.pick_mail_media()
                            }
                            AppButton {
                                visible: root.mediaPath !== ""
                                text: "Убрать вложение"
                                buttonType: "ghost"
                                onClicked: appController.clear_mail_media()
                            }
                            Item { Layout.fillWidth: true }
                            FieldLabel { text: messageArea.text.length + " симв." }
                        }
                    }

                    // Предпросмотр
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.preferredWidth: 1
                        spacing: 12

                        SectionTitle { title: "Предпросмотр" }

                        Rectangle {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Theme.radiusMedium
                            color: Theme.background
                            border.color: Theme.border
                            border.width: 1
                            clip: true

                            Rectangle {
                                id: bubble
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 18
                                width: Math.min(parent.width - 36, 360)
                                height: bubbleCol.implicitHeight + 24
                                radius: 14
                                color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.20)
                                border.color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.45)
                                border.width: 1

                                ColumnLayout {
                                    id: bubbleCol
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 12
                                    spacing: 8

                                    RowLayout {
                                        Layout.fillWidth: true
                                        visible: root.mediaPath !== ""
                                        spacing: 8
                                        Text {
                                            text: "\uE723"
                                            font.family: Theme.iconFont
                                            font.pixelSize: 16
                                            color: Theme.accent
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: root.fileName(root.mediaPath)
                                            color: Theme.textPrimary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontSizeNormal
                                            elide: Text.ElideMiddle
                                        }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: messageArea.text !== ""
                                        text: messageArea.text
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeNormal + 1
                                        wrapMode: Text.Wrap
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        visible: messageArea.text === "" && root.mediaPath === ""
                                        text: "Здесь появится ваше сообщение"
                                        color: Theme.textMuted
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontSizeNormal
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // ---- Шаг 4: параметры ----
            Surface {
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 24
                    spacing: 18

                    SectionTitle {
                        title: "Параметры"
                        hint: "Случайная пауза между сообщениями снижает риск ограничений. При FloodWait программа ждёт указанное Telegram время"
                    }

                    RowLayout {
                        spacing: 16
                        ColumnLayout {
                            spacing: 6
                            FieldLabel { text: "Пауза от, с" }
                            AppField { id: dMin; Layout.preferredWidth: 130; text: "5" }
                        }
                        ColumnLayout {
                            spacing: 6
                            FieldLabel { text: "Пауза до, с" }
                            AppField { id: dMax; Layout.preferredWidth: 130; text: "20" }
                        }
                    }

                    AppSwitch {
                        id: rotateSwitch
                        checked: true
                        text: "Распределять получателей между аккаунтами (иначе каждый аккаунт пишет всем)"
                    }

                    Text {
                        visible: root.paramError !== ""
                        text: root.paramError
                        color: Theme.error
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeNormal
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.border }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 10
                        StatCard { label: "Аккаунтов"; value: root.accCount; tone: Theme.accent }
                        StatCard { label: "Получателей"; value: root.parsed.list.length; tone: Theme.textPrimary }
                        StatCard { label: "Вложение"; value: root.mediaPath === "" ? "нет" : "есть"; tone: Theme.info }
                    }
                    FieldLabel { text: root.estimate() }

                    Item { Layout.fillHeight: true }
                }
            }
        }

        RowLayout {
            visible: !root.showRun
            Layout.fillWidth: true
            spacing: 10
            AppButton {
                text: "Назад"
                buttonType: "secondary"
                enabled: root.step > 0
                onClicked: root.step -= 1
            }
            Item { Layout.fillWidth: true }
            AppButton {
                visible: root.step < 3
                text: "Далее"
                enabled: root.canNext
                onClicked: root.step += 1
            }
            AppButton {
                visible: root.step === 3
                text: "Запустить рассылку"
                buttonType: "success"
                enabled: root.accCount > 0 && root.parsed.list.length > 0
                         && (messageArea.text.trim() !== "" || root.mediaPath !== "")
                onClicked: root.startMailing()
            }
        }

        // =============== Экран прогресса / результата ===============
        Surface {
            Layout.fillWidth: true
            Layout.preferredHeight: runCol.implicitHeight + 36
            visible: root.showRun && root.running

            ColumnLayout {
                id: runCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 18
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "Рассылка идёт…"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLarge
                        font.bold: true
                    }
                    AppButton {
                        text: "Остановить"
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

        RowLayout {
            Layout.fillWidth: true
            spacing: 10
            visible: root.showRun && !root.running && root.reportText !== ""
            StatCard { label: "Всего";     value: root.mstats.total; tone: Theme.textPrimary }
            StatCard { label: "Успешно";  value: root.mstats.ok;    tone: Theme.success }
            StatCard { label: "Ошибок";   value: root.mstats.fail;  tone: Theme.error }
            StatCard { label: "FloodWait"; value: root.mstats.flood; tone: Theme.warning }
        }

        Surface {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: root.showRun && !root.running && root.reportText !== ""

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: "Отчёт рассылки и причины ошибок"
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLarge
                        font.bold: true
                    }
                    AppButton {
                        text: "Сохранить .txt"
                        buttonType: "secondary"
                        onClicked: appController.save_mail_report()
                    }
                    AppButton { text: "Новая рассылка"; onClicked: root.resetRun() }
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

        RowLayout {
            Layout.fillWidth: true
            visible: root.showRun && !root.running && root.reportText === ""
            Item { Layout.fillWidth: true }
            AppButton { text: "Новая рассылка"; onClicked: root.resetRun() }
        }

        Item { Layout.fillHeight: true; visible: root.showRun && (root.running || root.reportText === "") }
    }

    Connections {
        target: appController

        function onMailMediaPicked(path) { root.mediaPath = path }

        function onSettingsLoaded(maxTasks, maxChecks, pause, mailMin, mailMax, rotate, tgPath, convertDir) {
            dMin.text = String(mailMin)
            dMax.text = String(mailMax)
            rotateSwitch.checked = rotate
        }

        function onMailStarted(taskId) {
            root.currentTask = taskId
            root.running = true
            root.progressValue = 0
            root.progressMessage = "Запуск…"
            root.reportText = ""
            root.errorText = ""
            root.mstats = { total: 0, ok: 0, fail: 0, flood: 0 }
        }

        function onMailProgress(value, message) {
            root.progressValue = value
            root.progressMessage = message
        }

        function onMailFinished(taskId, summary) {
            root.running = false
            var t = taskManager.get_task(taskId)
            var st = t ? t.status : "completed"
            if (st === "failed")
                root.errorText = "Рассылка завершилась с ошибкой: " + (t.error || "причина неизвестна")
            else if (st === "cancelled")
                root.errorText = "Рассылка остановлена. Уже отправленные сообщения отменить нельзя."
            else if (summary === "")
                root.errorText = "Нечего отправлять: проверьте аккаунты, список получателей и текст."
            root.reportText = summary
            if (summary !== "")
                root.mstats = root.parseSummary(summary)
        }
    }

    Component.onCompleted: appController.load_settings_to_ui()
}
