import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Item {
    id: root
    signal navigate(int page)

    property string statusFilter: ""
    property string groupFilter: ""

    // ширины колонок (общие для заголовка и строк)
    readonly property int cPhone: 150
    readonly property int cUser: 140
    readonly property int cFormat: 90
    readonly property int cStatus: 140
    readonly property int cGroup: 120
    readonly property int cChecked: 140

    readonly property var statusChips: [
        { key: "",          label: "Все",            tone: Theme.accent },
        { key: "active",    label: "Активные",       tone: Theme.success },
        { key: "spamblock", label: "Спамблок",       tone: Theme.warning },
        { key: "dead",      label: "Слетели",        tone: Theme.error },
        { key: "frozen",    label: "Заморожены",     tone: Theme.error },
        { key: "need_2fa",  label: "Нужен 2FA",      tone: Theme.info },
        { key: "unchecked", label: "Не проверялись", tone: Theme.textSecondary }
    ]

    function applyFilter() {
        accountsModel.set_filter(search.text, root.statusFilter, root.groupFilter)
    }

    function resetFilters() {
        search.text = ""
        root.statusFilter = ""
        root.groupFilter = ""
        applyFilter()
    }

    // Заголовок колонки с сортировкой
    component HeaderCell: Item {
        id: hc
        property string text: ""
        property string key: ""
        readonly property bool sorted: key !== "" && accountsModel.sortKey === key

        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Text {
                text: hc.text
                color: hc.sorted ? Theme.accent : Theme.textMuted
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSmall
                font.bold: true
            }
            Text {
                visible: hc.sorted
                text: accountsModel.sortAsc ? "▲" : "▼"
                color: Theme.accent
                font.pixelSize: 9
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea {
            anchors.fill: parent
            enabled: hc.key !== ""
            cursorShape: hc.key !== "" ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: accountsModel.sort_by(hc.key)
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 14

        PageHeader {
            title: "Аккаунты"
            subtitle: "Показано " + accountsModel.shown + " из " + accountsModel.total
            AppButton {
                text: "Импорт"
                onClicked: root.navigate(2)
            }
            AppButton {
                text: "Обновить"
                buttonType: "ghost"
                onClicked: appController.reload_accounts()
            }
            AppButton {
                text: "Выбрать видимые"
                buttonType: "secondary"
                enabled: accountsModel.shown > 0
                onClicked: accountsModel.select_all()
            }
        }

        SearchField {
            id: search
            Layout.preferredWidth: 380
            placeholderText: "Поиск по номеру, username, имени, заметке…"
            onTextChanged: root.applyFilter()
        }

        Flow {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: root.statusChips
                delegate: FilterChip {
                    required property var modelData
                    text: modelData.label
                    tone: modelData.tone
                    count: modelData.key === "" ? accountsModel.total
                                              : (accountsModel.statusCounts[modelData.key] || 0)
                    checked: root.statusFilter === modelData.key
                    onClicked: {
                        root.statusFilter = modelData.key
                        root.applyFilter()
                    }
                }
            }
        }

        Flow {
            Layout.fillWidth: true
            spacing: 8
            visible: accountsModel.groups.length > 0
            Repeater {
                model: [""].concat(accountsModel.groups)
                delegate: FilterChip {
                    required property var modelData
                    text: modelData === "" ? "Все группы" : modelData
                    checked: root.groupFilter === modelData
                    onClicked: {
                        root.groupFilter = modelData
                        root.applyFilter()
                    }
                }
            }
        }

        // ---------------- Таблица ----------------
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: Theme.radiusLarge
            color: Theme.surface
            border.color: Theme.border
            border.width: 1
            clip: true

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 42

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        spacing: 10

                        Rectangle {
                            readonly property bool on: accountsModel.shown > 0
                                                      && accountsModel.selectedCount >= accountsModel.shown
                            Layout.preferredWidth: 20
                            Layout.preferredHeight: 20
                            radius: 6
                            color: on ? Theme.accent : "transparent"
                            border.color: on ? Theme.accent : Theme.textMuted
                            border.width: 1
                            Text {
                                anchors.centerIn: parent
                                visible: parent.on
                                text: "\uE73E"
                                font.family: Theme.iconFont
                                font.pixelSize: 12
                                color: Theme.textOnAccent
                            }
                            TapHandler {
                                onTapped: {
                                    if (parent.on) accountsModel.clear_selection()
                                    else accountsModel.select_all()
                                }
                            }
                        }

                        HeaderCell { text: "Телефон";  key: "phone";    Layout.preferredWidth: root.cPhone;   Layout.fillHeight: true }
                        HeaderCell { text: "Username"; key: "username"; Layout.preferredWidth: root.cUser;    Layout.fillHeight: true }
                        HeaderCell { text: "Имя";      key: "name";     Layout.fillWidth: true;               Layout.fillHeight: true }
                        HeaderCell { text: "Формат";   key: "format";   Layout.preferredWidth: root.cFormat;  Layout.fillHeight: true }
                        HeaderCell { text: "Статус";   key: "status";   Layout.preferredWidth: root.cStatus;  Layout.fillHeight: true }
                        HeaderCell { text: "Группа";   key: "group";    Layout.preferredWidth: root.cGroup;   Layout.fillHeight: true }
                        HeaderCell { text: "Проверен"; key: "checked";  Layout.preferredWidth: root.cChecked; Layout.fillHeight: true }
                    }

                    Rectangle {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: 1
                        color: Theme.border
                    }
                }

                ListView {
                    id: list
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    model: accountsModel
                    reuseItems: true
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }

                    delegate: Rectangle {
                        id: row
                        required property int accountId
                        required property string phone
                        required property string username
                        required property string name
                        required property string format
                        required property string status
                        required property string statusReason
                        required property string checkedAtText
                        required property string group
                        required property bool selected

                        width: list.width
                        height: 46
                        color: selected ? Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.12)
                                        : (hh.hovered ? Theme.surfaceHover : "transparent")
                        Behavior on color { ColorAnimation { duration: 90 } }

                        HoverHandler { id: hh }
                        TapHandler { onTapped: accountsModel.set_selected(row.accountId, !row.selected) }

                        ToolTip.visible: hh.hovered && row.statusReason !== ""
                        ToolTip.delay: 500
                        ToolTip.text: row.statusReason

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 16
                            anchors.rightMargin: 16
                            spacing: 10

                            Rectangle {
                                Layout.preferredWidth: 20
                                Layout.preferredHeight: 20
                                radius: 6
                                color: row.selected ? Theme.accent : "transparent"
                                border.color: row.selected ? Theme.accent : Theme.textMuted
                                border.width: 1
                                Text {
                                    anchors.centerIn: parent
                                    visible: row.selected
                                    text: "\uE73E"
                                    font.family: Theme.iconFont
                                    font.pixelSize: 12
                                    color: Theme.textOnAccent
                                }
                            }
                            Text {
                                Layout.preferredWidth: root.cPhone
                                text: row.phone || "—"
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeNormal
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.preferredWidth: root.cUser
                                text: row.username ? "@" + row.username : "—"
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeNormal
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: row.name || "—"
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeNormal
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.preferredWidth: root.cFormat
                                text: row.format
                                color: Theme.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall + 1
                            }
                            Item {
                                Layout.preferredWidth: root.cStatus
                                Layout.fillHeight: true
                                Badge {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: Theme.statusLabel(row.status)
                                    badgeType: Theme.statusBadgeType(row.status)
                                }
                            }
                            Text {
                                Layout.preferredWidth: root.cGroup
                                text: row.group || "—"
                                color: Theme.textSecondary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall + 1
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.preferredWidth: root.cChecked
                                text: row.checkedAtText || "—"
                                color: Theme.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall + 1
                            }
                        }

                        Rectangle {
                            anchors.bottom: parent.bottom
                            width: parent.width
                            height: 1
                            color: Theme.border
                            opacity: 0.5
                        }
                    }
                }
            }

            EmptyState {
                anchors.centerIn: parent
                visible: accountsModel.total === 0
                glyph: "\uE716"
                title: "Аккаунтов пока нет"
                subtitle: "Импортируйте tdata или сессии Telethon / Pyrogram — папкой или .zip"
                AppButton { text: "Импортировать"; onClicked: root.navigate(2) }
            }

            EmptyState {
                anchors.centerIn: parent
                visible: accountsModel.total > 0 && accountsModel.shown === 0
                glyph: "\uE721"
                title: "Ничего не найдено"
                subtitle: "Измените запрос или сбросьте фильтры"
                AppButton { text: "Сбросить фильтры"; buttonType: "secondary"; onClicked: root.resetFilters() }
            }
        }

        // ---------------- Панель массовых действий ----------------
        Item {
            id: bulk
            property real h: accountsModel.selectedCount > 0 ? 58 : 0
            Layout.fillWidth: true
            Layout.preferredHeight: h
            clip: true
            Behavior on h { NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic } }

            Rectangle {
                anchors.fill: parent
                anchors.topMargin: 2
                radius: Theme.radiusLarge
                color: Theme.surface
                border.color: Theme.accent
                border.width: 1

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 12
                    spacing: Theme.spacingSmall

                    Text {
                        text: "Выбрано: " + accountsModel.selectedCount
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeNormal
                        font.bold: true
                    }
                    Item { Layout.fillWidth: true }
                    AppButton {
                        text: "Проверить"
                        onClicked: {
                            appController.start_check_selected(true)
                            root.navigate(4)
                        }
                    }
                    AppButton { text: "Конвертировать"; buttonType: "secondary"; onClicked: root.navigate(3) }
                    AppButton { text: "Рассылка";       buttonType: "secondary"; onClicked: root.navigate(5) }
                    AppButton { text: "Управление";     buttonType: "secondary"; onClicked: root.navigate(1) }
                    // Portable — только при выборе ровно одного аккаунта
                    AppButton {
                        text: "Portable"
                        buttonType: "secondary"
                        visible: accountsModel.selectedCount === 1
                        onClicked: appController.launch_portable_first_selected()
                    }
                    AppButton { text: "Снять выбор";    buttonType: "ghost";     onClicked: accountsModel.clear_selection() }
                }
            }
        }
    }
}
