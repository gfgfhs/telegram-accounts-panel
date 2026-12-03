import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: root
    visible: true
    width: 1360
    height: 840
    minimumWidth: 1100
    minimumHeight: 650
    title: "Панель управления Telegram-аккаунтами"
    color: Theme.background
    // Безрамочное окно со своей панелью заголовка (ТЗ: опция). Чтобы вернуть стандартную
    // рамку Windows - замените flags на Qt.Window и уберите TitleBar и ResizeEdge.
    flags: Qt.Window | Qt.FramelessWindowHint

    property int currentPage: 0
    property int runningTasks: 0

    palette {
        window: Theme.background
        windowText: Theme.textPrimary
        base: Theme.surface
        alternateBase: Theme.surfaceHover
        text: Theme.textPrimary
        button: Theme.surfaceHover
        buttonText: Theme.textPrimary
        highlight: Theme.accent
        highlightedText: Theme.textOnAccent
    }

    // Меню: 4 пункта вместо 9. Номера страниц = порядок в StackLayout ниже.
    readonly property var navGroups: [
        { title: "Аккаунты", glyph: "\uE716", items: [
            { title: "Список",      page: 0 },
            { title: "Управление",  page: 1 },
            { title: "Импорт",      page: 2 },
            { title: "Конвертация", page: 3 },
            { title: "Проверки",    page: 4 }
        ] },
        { title: "Рассылка", glyph: "\uE715", page: 5 },
        { title: "Задачи", glyph: "\uE8FD", items: [
            { title: "Задачи", page: 6 },
            { title: "Журнал",  page: 7 }
        ] },
        { title: "Настройки", glyph: "\uE713", page: 8 }
    ]

    onCurrentPageChanged: {
        // сброс opacity перед анимацией — без «вспышки» и залипания
        stack.opacity = 0
        pageFade.restart()
    }

    function goTo(page) { root.currentPage = page }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        TitleBar {
            Layout.fillWidth: true
            window: root
            title: root.title
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 0

            // ---------------- Боковая панель ----------------
            Rectangle {
                Layout.preferredWidth: Theme.sideMenuWidth
                Layout.fillHeight: true
                color: Theme.sidebar

                Rectangle {
                    anchors.right: parent.right
                    width: 1
                    height: parent.height
                    color: Theme.border
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Theme.spacingMedium
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 8
                        Layout.bottomMargin: Theme.spacingLarge
                        Layout.leftMargin: 6
                        spacing: 10

                        Rectangle {
                            Layout.preferredWidth: 38
                            Layout.preferredHeight: 38
                            radius: 12
                            color: Theme.accent
                            Text {
                                anchors.centerIn: parent
                                text: "\uE724"
                                font.family: Theme.iconFont
                                font.pixelSize: 18
                                color: Theme.textOnAccent
                            }
                        }
                        ColumnLayout {
                            spacing: 0
                            Text {
                                text: "TG Panel"
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeLarge
                                font.bold: true
                            }
                            Text {
                                text: "Управление аккаунтами"
                                color: Theme.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                            }
                        }
                    }

                    Repeater {
                        model: root.navGroups
                        delegate: NavGroup {
                            required property var modelData
                            title: modelData.title
                            glyph: modelData.glyph
                            subItems: modelData.items !== undefined ? modelData.items : []
                            directPage: modelData.page !== undefined ? modelData.page : -1
                            currentPage: root.currentPage
                            expanded: modelData.title === "Аккаунты"
                            badgeCount: modelData.title === "Задачи" ? root.runningTasks : 0
                            onPageRequested: function(page) { root.goTo(page) }
                        }
                    }

                    Item { Layout.fillHeight: true }

                    Surface {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 64
                        radius: Theme.radiusMedium
                        shadow: false

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 2
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "Аккаунтов: " + accountsModel.total
                                color: Theme.textPrimary
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeNormal
                                font.bold: true
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "Выбрано: " + accountsModel.selectedCount
                                color: accountsModel.selectedCount > 0 ? Theme.accent : Theme.textMuted
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSmall
                            }
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "v1.0.0"
                        color: Theme.textMuted
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                    }
                }
            }

            // ---------------- Контент ----------------
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: Theme.background

                StackLayout {
                    id: stack
                    anchors.fill: parent
                    anchors.margins: 28
                    anchors.topMargin: 24
                    currentIndex: root.currentPage
                    opacity: 1

                    AccountsPage { onNavigate: function(page) { root.goTo(page) } }
                    ManagePage { }
                    ImportPage { }
                    ConvertPage { onNavigate: function(page) { root.goTo(page) } }
                    ChecksPage { }
                    MailingPage { onNavigate: function(page) { root.goTo(page) } }
                    TasksPage { }
                    LogPage { }
                    SettingsPage { }
                }

                NumberAnimation {
                    id: pageFade
                    target: stack
                    property: "opacity"
                    from: 0
                    to: 1
                    duration: 160
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    // Тонкая рамка по краю окна
    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.color: Theme.border
        border.width: 1
        z: 200
    }

    // Края для изменения размера
    ResizeEdge { window: root; edges: Qt.LeftEdge;   z: 150; anchors.left: parent.left;   anchors.top: parent.top;    anchors.bottom: parent.bottom; anchors.topMargin: 10; anchors.bottomMargin: 10; width: 5 }
    ResizeEdge { window: root; edges: Qt.RightEdge;  z: 150; anchors.right: parent.right; anchors.top: parent.top;    anchors.bottom: parent.bottom; anchors.topMargin: 10; anchors.bottomMargin: 10; width: 5 }
    ResizeEdge { window: root; edges: Qt.TopEdge;    z: 150; anchors.top: parent.top;     anchors.left: parent.left;   anchors.right: parent.right;   anchors.leftMargin: 10; anchors.rightMargin: 10; height: 4 }
    ResizeEdge { window: root; edges: Qt.BottomEdge; z: 150; anchors.bottom: parent.bottom; anchors.left: parent.left; anchors.right: parent.right;   anchors.leftMargin: 10; anchors.rightMargin: 10; height: 5 }
    ResizeEdge { window: root; edges: Qt.LeftEdge | Qt.TopEdge;     z: 151; anchors.left: parent.left;   anchors.top: parent.top;       width: 10; height: 10 }
    ResizeEdge { window: root; edges: Qt.RightEdge | Qt.TopEdge;    z: 151; anchors.right: parent.right; anchors.top: parent.top;       width: 10; height: 10 }
    ResizeEdge { window: root; edges: Qt.LeftEdge | Qt.BottomEdge;  z: 151; anchors.left: parent.left;   anchors.bottom: parent.bottom; width: 10; height: 10 }
    ResizeEdge { window: root; edges: Qt.RightEdge | Qt.BottomEdge; z: 151; anchors.right: parent.right; anchors.bottom: parent.bottom; width: 10; height: 10 }

    Toast {
        id: toast
        z: 100
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 24
    }

    function notify(message) {
        var low = (message || "").toLowerCase()
        var bad = low.indexOf("error") >= 0 || low.indexOf("failed") >= 0 || low.indexOf("ошибка") >= 0
        toast.show(message, bad ? "error" : "info")
    }

    Connections {
        target: appController
        function onManageStatus(message) { root.notify(message) }
        function onSettingsStatus(message) { root.notify(message) }
    }

    Connections {
        target: taskManager
        function onTaskAdded(taskId) { root.runningTasks += 1 }
        function onTaskFinished(taskId) { root.runningTasks = Math.max(0, root.runningTasks - 1) }
    }
}
