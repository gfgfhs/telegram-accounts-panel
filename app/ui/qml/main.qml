import ThemeModule 1.0
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: root
    visible: true
    width: 1280
    height: 820
    minimumWidth: 960
    minimumHeight: 600
    title: "Панель управления Telegram-аккаунтами"
    color: Theme.background
    flags: Qt.Window | Qt.FramelessWindowHint

    // 0 Аккаунты, 1 Управление, 2 Импорт, 3 Конвертация, 4 Проверки,
    // 5 Рассылка, 6 Задачи, 7 Журнал, 8 Настройки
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

    function goTo(page) { root.currentPage = page }

    onCurrentPageChanged: {
        stack.opacity = 0
        pageFade.restart()
    }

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
                    anchors.margins: 12
                    spacing: 4

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        Layout.bottomMargin: 16
                        Layout.leftMargin: 8
                        spacing: 2
                        Text {
                            text: "TG Panel"
                            color: Theme.textPrimary
                            font.family: Theme.fontFamily
                            font.pixelSize: 16
                            font.bold: true
                        }
                        Text {
                            text: "Аккаунты Telegram"
                            color: Theme.textMuted
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                        }
                    }

                    NavItem {
                        title: "Аккаунты"
                        glyph: "\uE716"
                        active: root.currentPage === 0
                        onClicked: root.goTo(0)
                    }
                    NavItem {
                        title: "Рассылка"
                        glyph: "\uE715"
                        active: root.currentPage === 5
                        onClicked: root.goTo(5)
                    }

                    Item { Layout.fillHeight: true }

                    NavItem {
                        title: "Настройки"
                        glyph: "\uE713"
                        active: root.currentPage === 8
                        onClicked: root.goTo(8)
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: Theme.background

                StackLayout {
                    id: stack
                    anchors.fill: parent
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
                    duration: 140
                    easing.type: Easing.OutCubic
                }
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: "transparent"
        border.color: Theme.border
        border.width: 1
        z: 200
    }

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
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 90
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
